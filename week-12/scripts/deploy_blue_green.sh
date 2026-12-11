#!/usr/bin/env bash
set -Eeuo pipefail

: "${IMAGE_URI:?IMAGE_URI is required}"
: "${EXPECTED_VERSION:?EXPECTED_VERSION is required}"
: "${LISTENER_ARN:?LISTENER_ARN is required}"
: "${CANDIDATE_LISTENER_ARN:?Required}"
: "${BLUE_TG:?BLUE_TG is required}"
: "${GREEN_TG:?GREEN_TG is required}"
: "${APP_URL:?APP_URL is required}"
: "${CANDIDATE_URL:?CANDIDATE_URL is required}"

CLUSTER="propertylite-capstone-cluster"
PREFIX="propertylite-capstone"

WORK_DIR=$(mktemp -d)
SWITCH_ATTEMPTED=0

cleanup() {
    rm -rf "$WORK_DIR"
}

rollback() {
    echo "Deployment failed."

    if [[ "$SWITCH_ATTEMPTED" == "1" ]]; then
        echo "Restoring previous production traffic."

        if aws elbv2 modify-listener \
            --listener-arn "$LISTENER_ARN" \
            --default-actions "file://$WORK_DIR/original.json" \
            > /dev/null; then
            echo "Previous listener configuration restored."
        else
            echo "CRITICAL: Manual rollback required." >&2
        fi
    else
        echo "Production traffic was not switched."
    fi
}

trap cleanup EXIT
trap rollback ERR

echo "Reading current production listener."

aws elbv2 describe-listeners \
    --listener-arns "$LISTENER_ARN" \
    --query 'Listeners[0].DefaultActions' \
    --output json > "$WORK_DIR/original.json"

ACTIVE_TG=$(jq -er '
    .[0].ForwardConfig.TargetGroups
    | map(select(.Weight == 100))
    | if length == 1 then .[0].TargetGroupArn
      else error("Unexpected traffic weights") end
' "$WORK_DIR/original.json")

if [[ "$ACTIVE_TG" == "$BLUE_TG" ]]; then
    ACTIVE="blue"
    CANDIDATE="green"
    CANDIDATE_TG="$GREEN_TG"
elif [[ "$ACTIVE_TG" == "$GREEN_TG" ]]; then
    ACTIVE="green"
    CANDIDATE="blue"
    CANDIDATE_TG="$BLUE_TG"
else
    echo "Unexpected active target group."
    exit 1
fi

echo "Active service: $ACTIVE"
echo "Candidate service: $CANDIDATE"

CURRENT_TASK=$(aws ecs describe-services \
    --cluster "$CLUSTER" \
    --services "$PREFIX-$ACTIVE" \
    --query 'services[0].taskDefinition' \
    --output text)

echo "Creating new task definition."

aws ecs describe-task-definition \
    --task-definition "$CURRENT_TASK" \
    --query taskDefinition \
    --output json |
jq --arg image "$IMAGE_URI" '
    del(
        .taskDefinitionArn,
        .revision,
        .status,
        .requiresAttributes,
        .compatibilities,
        .registeredAt,
        .registeredBy,
        .deregisteredAt
    )
    | (.containerDefinitions[]
       | select(.name == "propertylite")
       | .image) = $image
' > "$WORK_DIR/task.json"

NEW_TASK=$(aws ecs register-task-definition \
    --cli-input-json "file://$WORK_DIR/task.json" \
    --query 'taskDefinition.taskDefinitionArn' \
    --output text)

echo "New task revision: $NEW_TASK"

echo "Deploying candidate service."

aws ecs update-service \
    --cluster "$CLUSTER" \
    --service "$PREFIX-$CANDIDATE" \
    --task-definition "$NEW_TASK" \
    --desired-count 2 \
    > /dev/null

aws ecs wait services-stable \
    --cluster "$CLUSTER" \
    --services "$PREFIX-$CANDIDATE"

DEPLOYED_TASK=$(aws ecs describe-services \
    --cluster "$CLUSTER" \
    --services "$PREFIX-$CANDIDATE" \
    --query 'services[0].taskDefinition' \
    --output text)

[[ "$DEPLOYED_TASK" == "$NEW_TASK" ]]

echo "Waiting for healthy candidate targets."

HEALTHY=0

for attempt in $(seq 1 40); do
    HEALTHY=$(aws elbv2 describe-target-health \
        --target-group-arn "$CANDIDATE_TG" \
        --query "length(TargetHealthDescriptions[?TargetHealth.State=='healthy'])" \
        --output text)

    echo "Healthy candidate targets: $HEALTHY"

    if [[ "$HEALTHY" -eq 2 ]]; then
        break
    fi

    sleep 15
done

[[ "$HEALTHY" -eq 2 ]]

echo "Routing test listener to candidate."

aws elbv2 modify-listener \
    --listener-arn "$CANDIDATE_LISTENER_ARN" \
    --default-actions \
    "Type=forward,TargetGroupArn=$CANDIDATE_TG" \
    > /dev/null

validate_api() {
    local url="$1"

    curl -fsS --retry 5 --retry-all-errors \
        --max-time 20 "$url/health" |
    jq -e --arg version "$EXPECTED_VERSION" \
        '.status == "ok" and .version == $version'

    curl -fsS --max-time 20 "$url/properties" |
    jq -e 'type == "array" and length == 3'

    curl -fsS --max-time 20 \
        "$url/properties/DEMO-001" |
    jq -e '.L_ListingID == "DEMO-001"'

    local code

    code=$(curl -sS --max-time 20 \
        -o /dev/null -w "%{http_code}" \
        "$url/properties/INVALID-999")

    [[ "$code" == "404" ]]
}

echo "Validating candidate API."

validate_api "$CANDIDATE_URL"

echo "Candidate validation passed."

jq -n \
    --arg active "$ACTIVE_TG" \
    --arg candidate "$CANDIDATE_TG" \
    '[{
        Type: "forward",
        ForwardConfig: {
            TargetGroups: [
                {TargetGroupArn: $active, Weight: 0},
                {TargetGroupArn: $candidate, Weight: 100}
            ]
        }
    }]' > "$WORK_DIR/cutover.json"

echo "Switching production traffic."

SWITCH_ATTEMPTED=1

aws elbv2 modify-listener \
    --listener-arn "$LISTENER_ARN" \
    --default-actions "file://$WORK_DIR/cutover.json" \
    > /dev/null

sleep 15

echo "Validating production after cutover."

validate_api "$APP_URL"

SWITCH_ATTEMPTED=0

echo "Deployment successful."
echo "Production service: $CANDIDATE"
echo "Previous service retained: $ACTIVE"
echo "Application version: $EXPECTED_VERSION"
