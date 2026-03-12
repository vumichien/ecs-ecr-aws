import os
import json
import boto3

sagemaker_runtime = boto3.client("sagemaker-runtime")

SAGEMAKER_ENDPOINT_NAME = os.environ.get("SAGEMAKER_ENDPOINT_NAME", "")


def invoke_mistral(question: str, context_chunks: list[dict]) -> dict:
    """Build a prompt with retrieved context and invoke the SageMaker Mistral endpoint."""
    context_text = "\n\n---\n\n".join(
        chunk["text"] for chunk in context_chunks if chunk.get("text")
    )

    prompt = (
        f"<s>[INST] You are a helpful assistant. Use the following context to answer "
        f"the question. If the answer is not in the context, say so.\n\n"
        f"Context:\n{context_text}\n\n"
        f"Question: {question} [/INST]"
    )

    payload = {
        "inputs": prompt,
        "parameters": {
            "max_new_tokens": 1024,
            "temperature": 0.3,
            "top_p": 0.9,
            "do_sample": True,
        },
    }

    response = sagemaker_runtime.invoke_endpoint(
        EndpointName=SAGEMAKER_ENDPOINT_NAME,
        ContentType="application/json",
        Body=json.dumps(payload),
    )

    result = json.loads(response["Body"].read().decode("utf-8"))

    generated_text = ""
    if isinstance(result, list) and len(result) > 0:
        generated_text = result[0].get("generated_text", "")
    elif isinstance(result, dict):
        generated_text = result.get("generated_text", "")

    citations = [
        {"text": chunk["text"][:200], "source": chunk.get("source", "")}
        for chunk in context_chunks
    ]

    return {
        "answer": generated_text,
        "citations": citations,
        "model": "mistral-7b-instruct (SageMaker)",
    }
