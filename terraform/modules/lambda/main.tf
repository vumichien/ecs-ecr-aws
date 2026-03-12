data "aws_region" "current" {}

# --- IAM Role for Lambda functions ---

resource "aws_iam_role" "lambda_role" {
  name = "${var.name_prefix}-lambda-role-${var.suffix}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

resource "aws_iam_role_policy" "lambda_s3" {
  name = "lambda-s3-access"
  role = aws_iam_role.lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:DeleteObject",
          "s3:ListBucket"
        ]
        Resource = [
          var.document_bucket_arn,
          "${var.document_bucket_arn}/*"
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy" "lambda_dynamodb" {
  name = "lambda-dynamodb-access"
  role = aws_iam_role.lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "dynamodb:PutItem",
          "dynamodb:GetItem",
          "dynamodb:DeleteItem",
          "dynamodb:Scan",
          "dynamodb:Query",
          "dynamodb:UpdateItem"
        ]
        Resource = [var.metadata_table_arn]
      }
    ]
  })
}

resource "aws_iam_role_policy" "lambda_bedrock" {
  name = "lambda-bedrock-access"
  role = aws_iam_role.lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "bedrock:InvokeModel",
          "bedrock:InvokeModelWithResponseStream",
          "bedrock:Retrieve",
          "bedrock:RetrieveAndGenerate",
          "bedrock:GetInferenceProfile",
          "bedrock:ListInferenceProfiles",
          "bedrock:UseInferenceProfile",
          "bedrock:GetFoundationModel"
        ]
        Resource = ["*"]
      },
      {
        Effect = "Allow"
        Action = [
          "bedrock:StartIngestionJob",
          "bedrock:GetIngestionJob",
          "bedrock:ListIngestionJobs"
        ]
        Resource = ["*"]
      }
    ]
  })
}

resource "aws_iam_role_policy" "lambda_sagemaker" {
  count = var.enable_sagemaker_mistral ? 1 : 0
  name  = "lambda-sagemaker-access"
  role  = aws_iam_role.lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["sagemaker:InvokeEndpoint"]
        Resource = ["*"]
      }
    ]
  })
}

# --- Lambda Layer for shared dependencies ---

resource "null_resource" "pip_install" {
  triggers = {
    requirements_hash = filemd5("${path.module}/../../../backend/requirements.txt")
  }

  provisioner "local-exec" {
    command = <<-EOT
      pip install -r ${path.module}/../../../backend/requirements.txt -t ${path.module}/layer/python --upgrade --quiet
    EOT
  }
}

data "archive_file" "lambda_layer" {
  type        = "zip"
  source_dir  = "${path.module}/layer"
  output_path = "${path.module}/dist/layer.zip"
  depends_on  = [null_resource.pip_install]
}

resource "aws_lambda_layer_version" "dependencies" {
  filename            = data.archive_file.lambda_layer.output_path
  source_code_hash    = data.archive_file.lambda_layer.output_base64sha256
  layer_name          = "${var.name_prefix}-deps-${var.suffix}"
  compatible_runtimes = ["python3.12"]
}

# --- Package backend code ---

data "archive_file" "backend_code" {
  type        = "zip"
  source_dir  = "${path.module}/../../../backend"
  output_path = "${path.module}/dist/backend.zip"
  excludes    = ["__pycache__", "*.pyc", "requirements.txt"]
}

# --- Lambda Functions ---

resource "aws_lambda_function" "upload" {
  function_name    = "${var.name_prefix}-upload-${var.suffix}"
  filename         = data.archive_file.backend_code.output_path
  source_code_hash = data.archive_file.backend_code.output_base64sha256
  handler          = "handlers.upload.handler"
  runtime          = "python3.12"
  timeout          = 60
  memory_size      = 512
  role             = aws_iam_role.lambda_role.arn
  layers           = [aws_lambda_layer_version.dependencies.arn]

  environment {
    variables = {
      DOCUMENT_BUCKET      = var.document_bucket_name
      METADATA_TABLE       = var.metadata_table_name
      KNOWLEDGE_BASE_ID    = var.knowledge_base_id
      DATA_SOURCE_ID       = var.data_source_id
    }
  }
}

resource "aws_lambda_function" "query" {
  function_name    = "${var.name_prefix}-query-${var.suffix}"
  filename         = data.archive_file.backend_code.output_path
  source_code_hash = data.archive_file.backend_code.output_base64sha256
  handler          = "handlers.query.handler"
  runtime          = "python3.12"
  timeout          = 120
  memory_size      = 512
  role             = aws_iam_role.lambda_role.arn
  layers           = [aws_lambda_layer_version.dependencies.arn]

  environment {
    variables = {
      KNOWLEDGE_BASE_ID        = var.knowledge_base_id
      BEDROCK_CLAUDE_MODEL_ID  = var.bedrock_claude_model_id
      BEDROCK_NOVA_MODEL_ID    = var.bedrock_nova_model_id
      EMBEDDING_MODEL_ID       = var.embedding_model_id
      ENABLE_SAGEMAKER         = tostring(var.enable_sagemaker_mistral)
      SAGEMAKER_ENDPOINT_NAME  = var.sagemaker_endpoint_name
      METADATA_TABLE           = var.metadata_table_name
    }
  }
}

resource "aws_lambda_function" "documents" {
  function_name    = "${var.name_prefix}-documents-${var.suffix}"
  filename         = data.archive_file.backend_code.output_path
  source_code_hash = data.archive_file.backend_code.output_base64sha256
  handler          = "handlers.documents.handler"
  runtime          = "python3.12"
  timeout          = 30
  memory_size      = 256
  role             = aws_iam_role.lambda_role.arn
  layers           = [aws_lambda_layer_version.dependencies.arn]

  environment {
    variables = {
      DOCUMENT_BUCKET   = var.document_bucket_name
      METADATA_TABLE    = var.metadata_table_name
      KNOWLEDGE_BASE_ID = var.knowledge_base_id
      DATA_SOURCE_ID    = var.data_source_id
    }
  }
}

# --- CloudWatch Log Groups ---

resource "aws_cloudwatch_log_group" "upload" {
  name              = "/aws/lambda/${aws_lambda_function.upload.function_name}"
  retention_in_days = 14
}

resource "aws_cloudwatch_log_group" "query" {
  name              = "/aws/lambda/${aws_lambda_function.query.function_name}"
  retention_in_days = 14
}

resource "aws_cloudwatch_log_group" "documents" {
  name              = "/aws/lambda/${aws_lambda_function.documents.function_name}"
  retention_in_days = 14
}
