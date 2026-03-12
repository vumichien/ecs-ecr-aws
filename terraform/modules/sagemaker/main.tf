data "aws_region" "current" {}
data "aws_caller_identity" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.name
}

# --- IAM Role for SageMaker ---

resource "aws_iam_role" "sagemaker" {
  name = "${var.name_prefix}-sagemaker-role-${var.suffix}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "sagemaker.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "sagemaker_full" {
  role       = aws_iam_role.sagemaker.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSageMakerFullAccess"
}

resource "aws_iam_role_policy" "sagemaker_ecr" {
  name = "sagemaker-ecr-access"
  role = aws_iam_role.sagemaker.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer"
        ]
        Resource = ["*"]
      }
    ]
  })
}

# --- SageMaker Model (HuggingFace TGI with Mistral 7B) ---

locals {
  tgi_image_uri = "763104351884.dkr.ecr.${local.region}.amazonaws.com/huggingface-pytorch-tgi-inference:2.1.1-tgi1.4.2-gpu-py310-cu121-ubuntu22.04"
}

resource "aws_sagemaker_model" "mistral" {
  name               = "${var.name_prefix}-mistral7b-${var.suffix}"
  execution_role_arn = aws_iam_role.sagemaker.arn

  primary_container {
    image = local.tgi_image_uri

    environment = {
      HF_MODEL_ID             = "mistralai/Mistral-7B-Instruct-v0.2"
      SM_NUM_GPUS             = "1"
      MAX_INPUT_LENGTH        = "4096"
      MAX_TOTAL_TOKENS        = "8192"
      HF_MODEL_QUANTIZE       = "bitsandbytes"
    }
  }
}

resource "aws_sagemaker_endpoint_configuration" "mistral" {
  name = "${var.name_prefix}-mistral7b-epc-${var.suffix}"

  production_variants {
    variant_name           = "primary"
    model_name             = aws_sagemaker_model.mistral.name
    initial_instance_count = 1
    instance_type          = var.instance_type
    initial_variant_weight = 1.0
  }
}

resource "aws_sagemaker_endpoint" "mistral" {
  name                 = "${var.name_prefix}-mistral7b-${var.suffix}"
  endpoint_config_name = aws_sagemaker_endpoint_configuration.mistral.name
}
