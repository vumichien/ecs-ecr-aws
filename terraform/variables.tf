variable "aws_region" {
  description = "AWS region for all resources"
  type        = string
  default     = "ap-northeast-1"
}

variable "project_name" {
  description = "Project name used for resource naming and tagging"
  type        = string
  default     = "rag-demo"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"
}

# --- Bedrock Model Configuration ---

variable "bedrock_claude_model_id" {
  description = "Bedrock model ID for Claude"
  type        = string
  default     = "anthropic.claude-3-5-sonnet-20241022-v2:0"
}

variable "bedrock_nova_model_id" {
  description = "Bedrock model ID for Amazon Nova Pro"
  type        = string
  default     = "amazon.nova-pro-v1:0"
}

variable "embedding_model_id" {
  description = "Bedrock embedding model ID"
  type        = string
  default     = "amazon.titan-embed-text-v2:0"
}

# --- Knowledge Base Configuration ---

variable "kb_chunking_strategy" {
  description = "Chunking strategy for Knowledge Base data source"
  type        = string
  default     = "FIXED_SIZE"

  validation {
    condition     = contains(["FIXED_SIZE", "HIERARCHICAL", "SEMANTIC", "NONE"], var.kb_chunking_strategy)
    error_message = "Must be one of: FIXED_SIZE, HIERARCHICAL, SEMANTIC, NONE."
  }
}

variable "kb_chunk_max_tokens" {
  description = "Maximum tokens per chunk (FIXED_SIZE strategy)"
  type        = number
  default     = 512
}

variable "kb_chunk_overlap_percentage" {
  description = "Overlap percentage between chunks (FIXED_SIZE strategy)"
  type        = number
  default     = 20
}

# --- SageMaker (Optional) ---

variable "enable_sagemaker_mistral" {
  description = "Enable self-hosted Mistral 7B on SageMaker"
  type        = bool
  default     = false
}

variable "sagemaker_instance_type" {
  description = "SageMaker instance type for Mistral 7B"
  type        = string
  default     = "ml.g5.xlarge"
}

# --- Frontend ---

variable "frontend_build_path" {
  description = "Path to the built frontend assets (relative to terraform dir)"
  type        = string
  default     = "../frontend/dist"
}

# --- Authentication (Cognito + Google) ---

variable "google_client_id" {
  description = "Google OAuth 2.0 client ID (from Google Cloud Console). Leave empty to disable Google sign-in."
  type        = string
  default     = ""
}

variable "google_client_secret" {
  description = "Google OAuth 2.0 client secret"
  type        = string
  default     = ""
  sensitive   = true
}
