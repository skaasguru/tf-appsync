import os
import uuid
from datetime import datetime, timezone
import boto3

TABLE_NAME = os.environ["TABLE_NAME"]

def handler(event, context):
    dynamodb = boto3.resource("dynamodb")
    table = dynamodb.Table(TABLE_NAME)
    input_data = event.get("arguments", {}).get("input", {})
    post_id = input_data.get("postId")
    author_id = input_data.get("authorId")
    content = input_data.get("content")
    if not post_id or not author_id or content is None:
        raise ValueError("postId, authorId, and content are required")
    # Optionally validate post exists
    post_resp = table.get_item(Key={"PK": f"POST#{post_id}", "SK": "METADATA"})
    if "Item" not in post_resp:
        raise ValueError(f"Post {post_id} not found")
    comment_id = str(uuid.uuid4())
    created_at = datetime.now(timezone.utc).isoformat()
    item = {
        "PK": f"POST#{post_id}",
        "SK": f"COMMENT#{comment_id}",
        "id": comment_id,
        "postId": post_id,
        "authorId": author_id,
        "content": content,
        "createdAt": created_at,
    }
    table.put_item(Item=item)
    return {
        "id": comment_id,
        "postId": post_id,
        "authorId": author_id,
        "content": content,
        "createdAt": created_at,
    }
