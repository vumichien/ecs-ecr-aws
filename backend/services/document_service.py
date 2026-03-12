import os
import uuid
import time
import boto3
from boto3.dynamodb.conditions import Attr

s3 = boto3.client("s3")
dynamodb = boto3.resource("dynamodb")

DOCUMENT_BUCKET = os.environ.get("DOCUMENT_BUCKET", "")
METADATA_TABLE = os.environ.get("METADATA_TABLE", "")


def get_table():
    return dynamodb.Table(METADATA_TABLE)


def upload_document(file_content: bytes, filename: str, content_type: str) -> dict:
    document_id = str(uuid.uuid4())
    s3_key = f"documents/{document_id}/{filename}"

    s3.put_object(
        Bucket=DOCUMENT_BUCKET,
        Key=s3_key,
        Body=file_content,
        ContentType=content_type,
    )

    metadata = {
        "document_id": document_id,
        "filename": filename,
        "s3_key": s3_key,
        "content_type": content_type,
        "file_size": len(file_content),
        "status": "indexing",
        "created_at": int(time.time()),
    }

    get_table().put_item(Item=metadata)
    return metadata


def mark_document_indexed(document_id: str) -> None:
    """Update document status to 'indexed' after KB sync completes."""
    get_table().update_item(
        Key={"document_id": document_id},
        UpdateExpression="SET #s = :v",
        ExpressionAttributeNames={"#s": "status"},
        ExpressionAttributeValues={":v": "indexed"},
    )


def mark_all_indexing_complete() -> None:
    """Mark all documents currently in 'indexing' state as 'indexed'."""
    table = get_table()
    response = table.scan(FilterExpression=Attr("status").eq("indexing"))
    for item in response.get("Items", []):
        table.update_item(
            Key={"document_id": item["document_id"]},
            UpdateExpression="SET #s = :v",
            ExpressionAttributeNames={"#s": "status"},
            ExpressionAttributeValues={":v": "indexed"},
        )


def list_documents() -> list:
    response = get_table().scan()
    items = response.get("Items", [])
    items.sort(key=lambda x: x.get("created_at", 0), reverse=True)
    return items


def delete_document(document_id: str) -> bool:
    table = get_table()
    item = table.get_item(Key={"document_id": document_id}).get("Item")
    if not item:
        return False

    s3_key = item.get("s3_key", "")
    if s3_key:
        s3.delete_object(Bucket=DOCUMENT_BUCKET, Key=s3_key)

    table.delete_item(Key={"document_id": document_id})
    return True


def get_document(document_id: str) -> dict | None:
    item = get_table().get_item(Key={"document_id": document_id}).get("Item")
    return item


def count_indexed_documents() -> int:
    """Count documents currently tracked in DynamoDB (source of truth)."""
    response = get_table().scan(
        Select="COUNT",
        FilterExpression=Attr("status").ne("deleted"),
    )
    return response.get("Count", 0)
