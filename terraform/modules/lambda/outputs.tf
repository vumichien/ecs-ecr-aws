output "upload_invoke_arn" {
  value = aws_lambda_function.upload.invoke_arn
}

output "upload_function_name" {
  value = aws_lambda_function.upload.function_name
}

output "query_invoke_arn" {
  value = aws_lambda_function.query.invoke_arn
}

output "query_function_name" {
  value = aws_lambda_function.query.function_name
}

output "docs_invoke_arn" {
  value = aws_lambda_function.documents.invoke_arn
}

output "docs_function_name" {
  value = aws_lambda_function.documents.function_name
}
