import json
import subprocess
import re

SOURCE = "Properties"
DESTINATION = "propertylite-capstone-properties"
REGION = "us-east-1"

ALLOWED_FIELDS = {
    "L_ListingID",
    "L_City",
    "L_Status",
    "L_SystemPrice"
}


def aws(*args):
    result = subprocess.run(
        ["aws", *args, "--region", REGION,
         "--output", "json"],
        check=True,
        capture_output=True,
        text=True
    )
    return json.loads(result.stdout or "{}")


source = aws(
    "dynamodb", "scan",
    "--table-name", SOURCE,
    "--consistent-read"
)

items = sorted(
    source["Items"],
    key=lambda item: item["L_ListingID"]["S"]
)

print("Source records:", len(items))

sanitized = []

for index, item in enumerate(items, start=1):
    clean = {
        "L_ListingID": {"S": f"DEMO-{index:03d}"}
    }

    for field in ["L_City", "L_Status"]:
        value = item.get(field, {}).get("S", "").strip()

        if re.fullmatch(r"[A-Za-z .'-]{1,60}", value):
            clean[field] = {"S": value}

    price = item.get("L_SystemPrice", {})
    value = price.get("N", price.get("S", ""))

    if re.fullmatch(r"\d+(\.\d+)?", value):
        clean["L_SystemPrice"] = {"N": value}

    assert set(clean).issubset(ALLOWED_FIELDS)
    sanitized.append(clean)

print("\nReview sanitized records before migration:")
print(json.dumps(sanitized, indent=2))

confirmation = input(
    "\nApproved for demo use? Type YES: "
)

if confirmation != "YES":
    print("Migration cancelled.")
    raise SystemExit(0)

for item in sanitized:
    aws(
        "dynamodb", "put-item",
        "--table-name", DESTINATION,
        "--item", json.dumps(item)
    )

print("\nMigration completed successfully.")
print("Records migrated:", len(sanitized))
print("Original source table unchanged.")
