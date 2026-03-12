import os
import json
import boto3

bedrock_agent_runtime = boto3.client("bedrock-agent-runtime")
bedrock_agent = boto3.client("bedrock-agent")

KNOWLEDGE_BASE_ID = os.environ.get("KNOWLEDGE_BASE_ID", "")
DATA_SOURCE_ID = os.environ.get("DATA_SOURCE_ID", "")
BEDROCK_CLAUDE_MODEL_ID = os.environ.get("BEDROCK_CLAUDE_MODEL_ID", "")
BEDROCK_NOVA_MODEL_ID = os.environ.get("BEDROCK_NOVA_MODEL_ID", "")


def _get_model_arn(model_id: str) -> str:
    """Return the modelArn to pass to RetrieveAndGenerate.
    - Full ARNs are passed through unchanged.
    - Cross-region inference profile short IDs (apac./us./eu.) are passed as-is.
    - Plain model IDs are wrapped in the foundation-model ARN format."""
    if model_id.startswith("arn:"):
        return model_id
    if model_id.startswith(("us.", "eu.", "apac.")):
        return model_id
    region = boto3.session.Session().region_name
    return f"arn:aws:bedrock:{region}::foundation-model/{model_id}"


def retrieve_and_generate(question: str, model_type: str = "claude") -> dict:
    """Single API call that retrieves context from KB and generates an answer."""
    model_id = (
        BEDROCK_CLAUDE_MODEL_ID if model_type == "claude" else BEDROCK_NOVA_MODEL_ID
    )
    model_arn = _get_model_arn(model_id)

    print(f"[RAG] RetrieveAndGenerate: kb={KNOWLEDGE_BASE_ID}, model={model_arn}, question={question[:100]}")

    response = bedrock_agent_runtime.retrieve_and_generate(
        input={"text": question},
        retrieveAndGenerateConfiguration={
            "type": "KNOWLEDGE_BASE",
            "knowledgeBaseConfiguration": {
                "knowledgeBaseId": KNOWLEDGE_BASE_ID,
                "modelArn": model_arn,
                "retrievalConfiguration": {
                    "vectorSearchConfiguration": {
                        "numberOfResults": 10,
                    }
                },
            },
        },
    )

    print(f"[RAG] Response output: {json.dumps(response.get('output', {}))[:500]}")
    print(f"[RAG] Citations count: {len(response.get('citations', []))}")

    output_text = response.get("output", {}).get("text", "")
    citations = []
    for citation in response.get("citations", []):
        for ref in citation.get("retrievedReferences", []):
            loc = ref.get("location", {})
            s3_loc = loc.get("s3Location", {})
            citations.append(
                {
                    "text": ref.get("content", {}).get("text", "")[:200],
                    "source": s3_loc.get("uri", ""),
                }
            )

    return {
        "answer": output_text,
        "citations": citations,
        "model": model_id,
    }


def retrieve_context(question: str, num_results: int = 5) -> list[dict]:
    """Retrieve relevant chunks from KB without generation (for SageMaker path)."""
    response = bedrock_agent_runtime.retrieve(
        knowledgeBaseId=KNOWLEDGE_BASE_ID,
        retrievalQuery={"text": question},
        retrievalConfiguration={
            "vectorSearchConfiguration": {
                "numberOfResults": num_results,
            }
        },
    )

    chunks = []
    for result in response.get("retrievalResults", []):
        content = result.get("content", {}).get("text", "")
        location = result.get("location", {}).get("s3Location", {}).get("uri", "")
        score = result.get("score", 0)
        chunks.append({"text": content, "source": location, "score": score})

    return chunks


def start_ingestion(knowledge_base_id: str, data_source_id: str) -> str:
    """Trigger a KB data source sync after new documents are uploaded."""
    response = bedrock_agent.start_ingestion_job(
        knowledgeBaseId=knowledge_base_id,
        dataSourceId=data_source_id,
    )
    return response.get("ingestionJob", {}).get("ingestionJobId", "")


def get_ingestion_status() -> dict:
    """Get the status of the most recent ingestion job."""
    if not KNOWLEDGE_BASE_ID or not DATA_SOURCE_ID:
        return {"status": "UNKNOWN", "message": "Knowledge Base not configured"}

    try:
        response = bedrock_agent.list_ingestion_jobs(
            knowledgeBaseId=KNOWLEDGE_BASE_ID,
            dataSourceId=DATA_SOURCE_ID,
            maxResults=1,
            sortBy={"attribute": "STARTED_AT", "order": "DESCENDING"},
        )
        jobs = response.get("ingestionJobSummaries", [])
        if not jobs:
            return {"status": "NO_JOBS", "message": "No documents have been indexed yet"}

        latest = jobs[0]
        status = latest.get("status", "UNKNOWN")
        stats = latest.get("statistics", {})
        return {
            "status": status,
            "started_at": str(latest.get("startedAt", "")),
            "updated_at": str(latest.get("updatedAt", "")),
            "documents_scanned": stats.get("numberOfDocumentsScanned", 0),
            "documents_indexed": stats.get("numberOfNewDocumentsIndexed", 0)
                + stats.get("numberOfModifiedDocumentsIndexed", 0),
            "documents_failed": stats.get("numberOfDocumentsFailed", 0),
        }
    except Exception as e:
        return {"status": "ERROR", "message": str(e)}
