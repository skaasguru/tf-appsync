import os
import boto3

TABLE_NAME = os.environ["TABLE_NAME"]

def handler(event, context):
    dynamodb = boto3.resource("dynamodb")
    table = dynamodb.Table(TABLE_NAME)
    post_id = event.get("arguments", {}).get("id")
    if not post_id:
        return None
    pk = f"POST#{post_id}"
    sk = "METADATA"
    resp = table.get_item(Key={"PK": pk, "SK": sk})
    item = resp.get("Item")
    if not item:
        return None
    return {
        "id": item["id"],
        "authorId": item["authorId"],
        "title": item["title"],
        "content": item["content"],
        "createdAt": item["createdAt"],
    }
