#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

echo "=== RAG Demo — Destroy All Resources ==="
echo ""
echo "WARNING: This will permanently delete all resources including:"
echo "  - S3 buckets and all documents"
echo "  - DynamoDB tables"
echo "  - Lambda functions"
echo "  - API Gateway"
echo "  - CloudFront distribution"
echo "  - Bedrock Knowledge Base"
echo "  - OpenSearch Serverless collection"
echo "  - SageMaker endpoint (if enabled)"
echo ""
read -p "Are you sure? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
  echo "Aborted."
  exit 0
fi

cd "$ROOT_DIR/terraform"

echo ""
echo "--- Emptying S3 buckets ---"
for bucket in $(terraform state list 2>/dev/null | grep 'aws_s3_bucket\.' | head -10); do
  BUCKET_NAME=$(terraform state show "$bucket" 2>/dev/null | grep 'bucket ' | head -1 | awk '{print $NF}' | tr -d '"' || true)
  if [ -n "$BUCKET_NAME" ]; then
    echo "Emptying s3://$BUCKET_NAME ..."
    aws s3 rm "s3://$BUCKET_NAME" --recursive 2>/dev/null || true
  fi
done

echo ""
echo "--- Terraform Destroy ---"
terraform destroy -auto-approve

echo ""
echo "=== All resources destroyed ==="
