$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RootDir = Split-Path -Parent $ScriptDir

Write-Host "=== RAG Demo - Destroy All Resources ===" -ForegroundColor Red
Write-Host ""
Write-Host "WARNING: This will permanently delete all resources including:" -ForegroundColor Yellow
Write-Host "  - S3 buckets and all documents"
Write-Host "  - DynamoDB tables"
Write-Host "  - Lambda functions"
Write-Host "  - API Gateway"
Write-Host "  - CloudFront distribution"
Write-Host "  - Bedrock Knowledge Base"
Write-Host "  - OpenSearch Serverless collection"
Write-Host "  - SageMaker endpoint (if enabled)"
Write-Host ""

$Confirm = Read-Host "Are you sure? Type 'yes' to proceed"
if ($Confirm -ne "yes") {
    Write-Host "Aborted." -ForegroundColor Yellow
    exit 0
}

Set-Location "$RootDir\terraform"

# -------------------------------------------------------
# Empty S3 buckets (required before terraform can delete them)
# -------------------------------------------------------
Write-Host ""
Write-Host "--- Emptying S3 buckets ---" -ForegroundColor Yellow

$BucketOutputs = @("frontend_bucket_name", "document_bucket_name")
foreach ($OutputName in $BucketOutputs) {
    try {
        $BucketName = terraform output -raw $OutputName 2>$null
        if ($BucketName -and $BucketName -ne "") {
            Write-Host "Emptying s3://$BucketName ..."
            aws s3 rm "s3://$BucketName" --recursive 2>$null
        }
    }
    catch {
        Write-Host "  Skipped $OutputName (not found or already empty)" -ForegroundColor DarkGray
    }
}

# -------------------------------------------------------
# Terraform Destroy
# -------------------------------------------------------
Write-Host ""
Write-Host "--- Terraform Destroy ---" -ForegroundColor Yellow

terraform destroy -auto-approve
if ($LASTEXITCODE -ne 0) { throw "terraform destroy failed" }

Write-Host ""
Write-Host "=== All resources destroyed ===" -ForegroundColor Green
Write-Host ""
