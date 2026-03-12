output "endpoint_name" {
  value = aws_sagemaker_endpoint.mistral.name
}

output "endpoint_arn" {
  value = aws_sagemaker_endpoint.mistral.arn
}
