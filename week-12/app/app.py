import os
import boto3
from flask import Flask, jsonify, request

app = Flask(__name__)

AWS_REGION = os.environ.get("AWS_REGION", "us-east-1")
TABLE_NAME = os.environ.get("DYNAMODB_TABLE", "Properties")

dynamodb = boto3.resource("dynamodb", region_name=AWS_REGION)
table = dynamodb.Table(TABLE_NAME)


def load_properties():
    response = table.scan()
    rows = response.get("Items", [])

    while "LastEvaluatedKey" in response:
        response = table.scan(
            ExclusiveStartKey=response["LastEvaluatedKey"]
        )
        rows.extend(response.get("Items", []))

    return rows


@app.route("/health")
def health():
    return jsonify({
        "status": "ok",
        "version": "1.3"
    })


@app.route("/properties")
def list_properties():
    city = request.args.get("city")
    rows = load_properties()

    if city:
        rows = [
            r for r in rows
            if str(r.get("L_City", "")).lower() == city.lower()
        ]

    return jsonify(rows[:50])


@app.route("/properties/<listing_id>")
def get_property(listing_id):
    response = table.get_item(
        Key={"L_ListingID": listing_id}
    )

    match = response.get("Item")

    if not match:
        return jsonify(error="not found"), 404

    return jsonify(match)


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
