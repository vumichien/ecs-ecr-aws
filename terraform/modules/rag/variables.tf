variable "name_prefix" {
  type = string
}

variable "suffix" {
  type = string
}

variable "document_bucket_arn" {
  description = "ARN of the S3 bucket containing documents"
  type        = string
}

variable "embedding_model_id" {
  description = "Bedrock embedding model ID"
  type        = string
}

variable "kb_chunking_strategy" {
  type    = string
  default = "FIXED_SIZE"
}

variable "kb_chunk_max_tokens" {
  type    = number
  default = 512
}

variable "kb_chunk_overlap_percentage" {
  type    = number
  default = 20
}
