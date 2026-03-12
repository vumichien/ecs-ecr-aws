import os
import traceback

from services.document_service import list_documents, delete_document, count_indexed_documents, mark_all_indexing_complete
from services.bedrock_service import get_ingestion_status, start_ingestion
from utils.response import success, error

KNOWLEDGE_BASE_ID = os.environ.get("KNOWLEDGE_BASE_ID", "")
DATA_SOURCE_ID = os.environ.get("DATA_SOURCE_ID", "")


def handler(event, context):
    try:
        http_method = event.get("requestContext", {}).get("http", {}).get("method", "GET")
        path_params = event.get("pathParameters") or {}
        raw_path = event.get("rawPath", "")

        if http_method == "GET" and raw_path.endswith("/ingestion-status"):
            status = get_ingestion_status()
            # When a sync completes, update all pending 'indexing' docs to 'indexed'
            if status.get("status") == "COMPLETE":
                mark_all_indexing_complete()
            # Override indexed count with actual DynamoDB count (source of truth)
            status["documents_indexed"] = count_indexed_documents()
            return success(status)

        if http_method == "GET":
            docs = list_documents()
            return success({"documents": docs})

        if http_method == "DELETE":
            document_id = path_params.get("id", "")
            if not document_id:
                return error("Missing document ID", 400)

            deleted = delete_document(document_id)
            if not deleted:
                return error("Document not found", 404)

            # Trigger KB re-sync so OpenSearch removes the deleted document's vectors
            ingestion_job_id = ""
            if KNOWLEDGE_BASE_ID and DATA_SOURCE_ID:
                ingestion_job_id = start_ingestion(KNOWLEDGE_BASE_ID, DATA_SOURCE_ID)

            return success({
                "message": f"Document {document_id} deleted",
                "ingestion_job_id": ingestion_job_id,
            })

        return error(f"Unsupported method: {http_method}", 405)

    except Exception as e:
        traceback.print_exc()
        return error(f"Operation failed: {str(e)}", 500)
