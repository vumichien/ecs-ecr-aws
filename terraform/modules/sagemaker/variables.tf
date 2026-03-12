variable "name_prefix" {
  type = string
}

variable "suffix" {
  type = string
}

variable "instance_type" {
  description = "SageMaker instance type for Mistral 7B"
  type        = string
  default     = "ml.g5.xlarge"
}
