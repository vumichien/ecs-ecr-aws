import os
import json
import base64
import traceback

from services.document_service import upload_document
from services.bedrock_service import start_ingestion
from utils.response import success, error

KNOWLEDGE_BASE_ID = os.environ.get("KNOWLEDGE_BASE_ID", "")
DATA_SOURCE_ID = os.environ.get("DATA_SOURCE_ID", "")

ALLOWED_TYPES = {
    "application/pdf": ".pdf",
    "application/vnd.openxmlformats-officedocument.wordprocessingml.document": ".docx",
    "application/msword": ".doc",
}


def handler(event, context):
    try:
        body = event.get("body", "")
        is_base64 = event.get("isBase64Encoded", False)

        if is_base64:
            body = base64.b64decode(body)
            payload = json.loads(body)
        else:
            payload = json.loads(body) if isinstance(body, str) else body

        file_content_b64 = payload.get("file_content", "")
        filename = payload.get("filename", "")
        content_type = payload.get("content_type", "")

        if not file_content_b64 or not filename:
            return error("Missing file_content or filename", 400)

        if content_type not in ALLOWED_TYPES:
            return error(
                f"Unsupported file type: {content_type}. Allowed: {list(ALLOWED_TYPES.keys())}",
                400,
            )

        file_bytes = base64.b64decode(file_content_b64)

        metadata = upload_document(file_bytes, filename, content_type)

        ingestion_job_id = ""
        if KNOWLEDGE_BASE_ID and DATA_SOURCE_ID:
            ingestion_job_id = start_ingestion(KNOWLEDGE_BASE_ID, DATA_SOURCE_ID)

        return success(
            {
                "message": "Document uploaded successfully",
                "document": metadata,
                "ingestion_job_id": ingestion_job_id,
            },
            201,
        )

    except Exception as e:
        traceback.print_exc()
        return error(f"Upload failed: {str(e)}", 500)
