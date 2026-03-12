output "api_endpoint" {
  description = "API Gateway endpoint URL"
  value       = module.api.api_endpoint
}

output "cloudfront_url" {
  description = "CloudFront distribution URL for the frontend"
  value       = module.frontend.cloudfront_url
}

output "document_bucket_name" {
  description = "S3 bucket name for document storage"
  value       = module.storage.document_bucket_name
}

output "knowledge_base_id" {
  description = "Bedrock Knowledge Base ID"
  value       = module.rag.knowledge_base_id
}

output "frontend_bucket_name" {
  description = "S3 bucket name for frontend assets"
  value       = module.frontend.frontend_bucket_name
}

output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID"
  value       = module.frontend.cloudfront_distribution_id
}

output "sagemaker_endpoint_name" {
  description = "SageMaker endpoint name (if enabled)"
  value       = var.enable_sagemaker_mistral ? module.sagemaker[0].endpoint_name : "not-enabled"
}

output "cognito_user_pool_id" {
  description = "Cognito User Pool ID"
  value       = module.auth.user_pool_id
}

output "cognito_client_id" {
  description = "Cognito App Client ID"
  value       = module.auth.user_pool_client_id
}

output "cognito_hosted_ui_url" {
  description = "Cognito Hosted UI URL"
  value       = module.auth.cognito_hosted_ui_url
}

output "cognito_google_redirect_uri" {
  description = "Set this as the Authorized redirect URI in Google Cloud Console"
  value       = module.auth.google_idp_redirect_uri
}
