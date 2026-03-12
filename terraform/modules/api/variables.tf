variable "name_prefix" {
  type = string
}

variable "upload_invoke_arn" {
  type = string
}

variable "upload_function_name" {
  type = string
}

variable "query_invoke_arn" {
  type = string
}

variable "query_function_name" {
  type = string
}

variable "docs_invoke_arn" {
  type = string
}

variable "docs_function_name" {
  type = string
}

variable "allowed_origins" {
  type    = list(string)
  default = ["*"]
}

variable "cognito_user_pool_id" {
  description = "Cognito User Pool ID for JWT authorizer"
  type        = string
}

variable "cognito_client_id" {
  description = "Cognito App Client ID for JWT audience"
  type        = string
}

variable "aws_region" {
  description = "AWS region (for Cognito issuer URL)"
  type        = string
}
