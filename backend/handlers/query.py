import os
import json
import traceback

from services.bedrock_service import retrieve_and_generate, retrieve_context
from services.sagemaker_service import invoke_mistral
from utils.response import success, error

ENABLE_SAGEMAKER = os.environ.get("ENABLE_SAGEMAKER", "false").lower() == "true"

VALID_MODELS = {"claude", "nova"}
if ENABLE_SAGEMAKER:
    VALID_MODELS.add("sagemaker-mistral")


def handler(event, context):
    try:
        body = event.get("body", "")
        payload = json.loads(body) if isinstance(body, str) else body

        question = payload.get("question", "").strip()
        model_type = payload.get("model", "claude").strip().lower()

        if not question:
            return error("Missing question", 400)

        if model_type not in VALID_MODELS:
            return error(
                f"Invalid model: {model_type}. Valid options: {sorted(VALID_MODELS)}",
                400,
            )

        print(f"[RAG] Question: {question}, model: {model_type}")

        if model_type == "sagemaker-mistral":
            if not ENABLE_SAGEMAKER:
                return error("SageMaker Mistral endpoint is not enabled", 400)

            chunks = retrieve_context(question, num_results=5)
            print(f"[RAG] Retrieved {len(chunks)} chunks for SageMaker")
            for i, c in enumerate(chunks):
                print(f"[RAG] Chunk {i}: score={c.get('score', 'N/A')}, source={c.get('source', 'N/A')}, text={c['text'][:100]}...")

            if not chunks:
                return success(
                    {
                        "answer": (
                            "No relevant content was found in the knowledge base. "
                            "This usually means the documents are still being indexed "
                            "(wait 1-2 minutes after upload) or the question doesn't "
                            "match the uploaded content. Try re-uploading and waiting "
                            "for the 'Indexing complete' status."
                        ),
                        "citations": [],
                        "model": "system",
                    }
                )
            result = invoke_mistral(question, chunks)
        else:
            result = retrieve_and_generate(question, model_type)

        return success(
            {
                "answer": result["answer"],
                "citations": result["citations"],
                "model": result["model"],
            }
        )

    except Exception as e:
        traceback.print_exc()
        return error(f"Query failed: {str(e)}", 500)
