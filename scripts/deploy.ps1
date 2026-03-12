$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RootDir = Split-Path -Parent $ScriptDir

Write-Host "=== RAG Demo - Deploy ===" -ForegroundColor Cyan

# -------------------------------------------------------
# Step 1: Terraform Init + Apply
# -------------------------------------------------------
Write-Host ""
Write-Host "--- Step 1: Terraform Apply ---" -ForegroundColor Yellow

Set-Location "$RootDir\terraform"

terraform init -upgrade
if ($LASTEXITCODE -ne 0) { throw "terraform init failed" }

terraform apply -auto-approve
if ($LASTEXITCODE -ne 0) { throw "terraform apply failed" }

$ApiEndpoint       = terraform output -raw api_endpoint
$CloudfrontUrl     = terraform output -raw cloudfront_url
$FrontendBucket    = terraform output -raw frontend_bucket_name
$CloudfrontDistId  = terraform output -raw cloudfront_distribution_id

Write-Host ""
Write-Host "API Endpoint     : $ApiEndpoint" -ForegroundColor Green
Write-Host "CloudFront URL   : $CloudfrontUrl" -ForegroundColor Green
Write-Host "Frontend Bucket  : $FrontendBucket" -ForegroundColor Green
Write-Host "CloudFront Dist  : $CloudfrontDistId" -ForegroundColor Green

# -------------------------------------------------------
# Step 2: Build Frontend
# -------------------------------------------------------
Write-Host ""
Write-Host "--- Step 2: Build Frontend ---" -ForegroundColor Yellow

Set-Location "$RootDir\frontend"

npm install
if ($LASTEXITCODE -ne 0) { throw "npm install failed" }

npm run build
if ($LASTEXITCODE -ne 0) { throw "npm run build failed" }

# -------------------------------------------------------
# Step 3: Upload Frontend to S3
# -------------------------------------------------------
Write-Host ""
Write-Host "--- Step 3: Upload Frontend to S3 ---" -ForegroundColor Yellow

if ($FrontendBucket) {
    aws s3 sync "$RootDir\frontend\dist" "s3://$FrontendBucket" --delete
    if ($LASTEXITCODE -ne 0) { throw "S3 sync failed" }

    Write-Host "Frontend uploaded to s3://$FrontendBucket" -ForegroundColor Green

    # Invalidate CloudFront cache
    if ($CloudfrontDistId) {
        Write-Host "Invalidating CloudFront cache..."
        aws cloudfront create-invalidation --distribution-id $CloudfrontDistId --paths "/*" | Out-Null
        Write-Host "CloudFront cache invalidated" -ForegroundColor Green
    }
}
else {
    Write-Host "WARNING: Could not determine S3 bucket name. Upload frontend manually." -ForegroundColor Red
}

# -------------------------------------------------------
# Done
# -------------------------------------------------------
Write-Host ""
Write-Host "=== Deployment Complete ===" -ForegroundColor Cyan

Set-Location "$RootDir\terraform"
terraform output

Write-Host ""
Write-Host "Visit: $CloudfrontUrl" -ForegroundColor Green
Write-Host ""
