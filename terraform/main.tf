resource "random_id" "suffix" {
  byte_length = 4
}

locals {
  name_prefix = "${var.project_name}-${var.environment}"
  suffix      = random_id.suffix.hex
}

# --- Storage: S3 + DynamoDB ---
module "storage" {
  source      = "./modules/storage"
  name_prefix = local.name_prefix
  suffix      = local.suffix
}

# --- RAG: Bedrock Knowledge Base ---
module "rag" {
  source = "./modules/rag"

  name_prefix                 = local.name_prefix
  suffix                      = local.suffix
  document_bucket_arn         = module.storage.document_bucket_arn
  embedding_model_id          = var.embedding_model_id
  kb_chunking_strategy        = var.kb_chunking_strategy
  kb_chunk_max_tokens         = var.kb_chunk_max_tokens
  kb_chunk_overlap_percentage = var.kb_chunk_overlap_percentage
}

# --- Lambda Functions ---
module "lambda" {
  source = "./modules/lambda"

  name_prefix              = local.name_prefix
  suffix                   = local.suffix
  document_bucket_name     = module.storage.document_bucket_name
  document_bucket_arn      = module.storage.document_bucket_arn
  metadata_table_name      = module.storage.metadata_table_name
  metadata_table_arn       = module.storage.metadata_table_arn
  knowledge_base_id        = module.rag.knowledge_base_id
  data_source_id           = module.rag.data_source_id
  bedrock_claude_model_id  = var.bedrock_claude_model_id
  bedrock_nova_model_id    = var.bedrock_nova_model_id
  embedding_model_id       = var.embedding_model_id
  enable_sagemaker_mistral = var.enable_sagemaker_mistral
  sagemaker_endpoint_name  = var.enable_sagemaker_mistral ? module.sagemaker[0].endpoint_name : ""
}

# --- Frontend: S3 + CloudFront (no deps on API/Auth — breaks circular ref) ---
module "frontend" {
  source = "./modules/frontend"

  name_prefix = local.name_prefix
  suffix      = local.suffix
}

# --- Auth: Cognito User Pool + Google IdP ---
module "auth" {
  source = "./modules/auth"

  name_prefix          = local.name_prefix
  suffix               = local.suffix
  google_client_id     = var.google_client_id
  google_client_secret = var.google_client_secret

  callback_urls = [
    module.frontend.cloudfront_url,
    "http://localhost:3000",
  ]
  logout_urls = [
    module.frontend.cloudfront_url,
    "http://localhost:3000",
  ]
}

# --- API Gateway ---
module "api" {
  source = "./modules/api"

  name_prefix          = local.name_prefix
  upload_invoke_arn    = module.lambda.upload_invoke_arn
  upload_function_name = module.lambda.upload_function_name
  query_invoke_arn     = module.lambda.query_invoke_arn
  query_function_name  = module.lambda.query_function_name
  docs_invoke_arn      = module.lambda.docs_invoke_arn
  docs_function_name   = module.lambda.docs_function_name

  allowed_origins = [
    module.frontend.cloudfront_url,
    "http://localhost:3000",
  ]

  cognito_user_pool_id = module.auth.user_pool_id
  cognito_client_id    = module.auth.user_pool_client_id
  aws_region           = var.aws_region
}

# --- SageMaker (Optional) ---
module "sagemaker" {
  source = "./modules/sagemaker"
  count  = var.enable_sagemaker_mistral ? 1 : 0

  name_prefix   = local.name_prefix
  suffix        = local.suffix
  instance_type = var.sagemaker_instance_type
}

# --- Write frontend .env.production (depends on all modules, no cycle) ---
resource "local_file" "frontend_env" {
  content = join("\n", [
    "VITE_API_ENDPOINT=${module.api.api_endpoint}",
    "VITE_COGNITO_DOMAIN=${module.auth.cognito_domain}",
    "VITE_COGNITO_CLIENT_ID=${module.auth.user_pool_client_id}",
    "VITE_COGNITO_REDIRECT_URI=${module.frontend.cloudfront_url}",
    "VITE_AWS_REGION=${var.aws_region}",
  ])
  filename = "${path.root}/../frontend/.env.production"
}
