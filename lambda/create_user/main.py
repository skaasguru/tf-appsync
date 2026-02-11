import os
import uuid
from datetime import datetime, timezone
import boto3

TABLE_NAME = os.environ["TABLE_NAME"]

def handler(event, context):
    dynamodb = boto3.resource("dynamodb")
    table = dynamodb.Table(TABLE_NAME)
    input_data = event.get("arguments", {}).get("input", {})
    username = input_data.get("username")
    if not username:
        raise ValueError("username is required")
    user_id = str(uuid.uuid4())
    created_at = datetime.now(timezone.utc).isoformat()
    gsi_sk = f"{created_at}#{user_id}"
    item = {
        "PK": f"USER#{user_id}",
        "SK": "METADATA",
        "id": user_id,
        "username": username,
        "createdAt": created_at,
        "GSI_PK": "USER",
        "GSI_SK": gsi_sk,
    }
    table.put_item(Item=item)
    return {
        "id": user_id,
        "username": username,
        "createdAt": created_at,
    }
