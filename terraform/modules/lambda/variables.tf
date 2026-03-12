variable "name_prefix" {
  type = string
}

variable "suffix" {
  type = string
}

variable "document_bucket_name" {
  type = string
}

variable "document_bucket_arn" {
  type = string
}

variable "metadata_table_name" {
  type = string
}

variable "metadata_table_arn" {
  type = string
}

variable "knowledge_base_id" {
  type = string
}

variable "data_source_id" {
  type = string
}

variable "bedrock_claude_model_id" {
  type = string
}

variable "bedrock_nova_model_id" {
  type = string
}

variable "embedding_model_id" {
  type = string
}

variable "enable_sagemaker_mistral" {
  type    = bool
  default = false
}

variable "sagemaker_endpoint_name" {
  type    = string
  default = ""
}
