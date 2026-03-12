#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

echo "=== RAG Demo — Deploy ==="

# 1. Terraform init + apply (creates infra + .env.production for frontend)
echo ""
echo "--- Step 1: Terraform Apply ---"
cd "$ROOT_DIR/terraform"

terraform init -upgrade
terraform apply -auto-approve

API_ENDPOINT=$(terraform output -raw api_endpoint)
FRONTEND_BUCKET=$(terraform output -raw cloudfront_url | sed 's|https://||')
CLOUDFRONT_DIST_ID=$(terraform output -raw cloudfront_url)
S3_BUCKET=$(terraform output -json | python3 -c "
import sys, json
data = json.load(sys.stdin)
# frontend module outputs the bucket name
print(data.get('cloudfront_url', {}).get('value', ''))
" 2>/dev/null || echo "")

echo "API Endpoint: $API_ENDPOINT"

# 2. Build frontend
echo ""
echo "--- Step 2: Build Frontend ---"
cd "$ROOT_DIR/frontend"

npm install
npm run build

# 3. Sync frontend to S3
echo ""
echo "--- Step 3: Upload Frontend to S3 ---"
cd "$ROOT_DIR/terraform"

FRONTEND_BUCKET_NAME=$(terraform output -raw cloudfront_url | sed 's|https://||' || true)

# Get the actual S3 bucket name from Terraform state
S3_BUCKET_NAME=$(terraform state show 'module.frontend.aws_s3_bucket.frontend' 2>/dev/null | grep 'bucket ' | head -1 | awk '{print $NF}' | tr -d '"' || true)

if [ -n "$S3_BUCKET_NAME" ]; then
  aws s3 sync "$ROOT_DIR/frontend/dist" "s3://$S3_BUCKET_NAME" --delete
  echo "Frontend uploaded to s3://$S3_BUCKET_NAME"

  # Invalidate CloudFront cache
  CF_DIST_ID=$(terraform state show 'module.frontend.aws_cloudfront_distribution.frontend' 2>/dev/null | grep '"id"' | head -1 | awk '{print $NF}' | tr -d '"' || true)
  if [ -n "$CF_DIST_ID" ]; then
    aws cloudfront create-invalidation --distribution-id "$CF_DIST_ID" --paths "/*" > /dev/null 2>&1 || true
    echo "CloudFront cache invalidated"
  fi
else
  echo "WARNING: Could not determine S3 bucket name. Upload frontend manually."
fi

# 4. Print outputs
echo ""
echo "=== Deployment Complete ==="
cd "$ROOT_DIR/terraform"
echo ""
terraform output
echo ""
echo "Visit the CloudFront URL above to access the RAG Demo UI."
