data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  account_id = data.aws_caller_identity.current.account_id
  region     = data.aws_region.current.name
}

# --- IAM Role for Bedrock Knowledge Base ---

resource "aws_iam_role" "kb_role" {
  name = "${var.name_prefix}-kb-role-${var.suffix}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "bedrock.amazonaws.com"
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = local.account_id
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "kb_s3_access" {
  name = "kb-s3-access"
  role = aws_iam_role.kb_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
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

resource "aws_iam_role_policy" "kb_bedrock_access" {
  name = "kb-bedrock-access"
  role = aws_iam_role.kb_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "bedrock:InvokeModel"
        ]
        Resource = [
          "arn:aws:bedrock:${local.region}::foundation-model/${var.embedding_model_id}"
        ]
      }
    ]
  })
}

# --- Bedrock Knowledge Base ---

resource "aws_bedrockagent_knowledge_base" "main" {
  name     = "${var.name_prefix}-kb-${var.suffix}"
  role_arn = aws_iam_role.kb_role.arn

  knowledge_base_configuration {
    type = "VECTOR"

    vector_knowledge_base_configuration {
      embedding_model_arn = "arn:aws:bedrock:${local.region}::foundation-model/${var.embedding_model_id}"
    }
  }

  storage_configuration {
    type = "OPENSEARCH_SERVERLESS"

    opensearch_serverless_configuration {
      collection_arn    = aws_opensearchserverless_collection.kb_vectors.arn
      vector_index_name = "bedrock-knowledge-base-default-index"

      field_mapping {
        vector_field   = "bedrock-knowledge-base-default-vector"
        text_field     = "AMAZON_BEDROCK_TEXT_CHUNK"
        metadata_field = "AMAZON_BEDROCK_METADATA"
      }
    }
  }

  depends_on = [
    aws_opensearchserverless_access_policy.kb_data,
    aws_iam_role_policy.kb_bedrock_access,
    aws_iam_role_policy.kb_aoss_access,
    opensearch_index.kb_index,
  ]
}

# --- Knowledge Base Data Source (S3) ---

resource "aws_bedrockagent_data_source" "s3" {
  name                 = "${var.name_prefix}-ds-${var.suffix}"
  knowledge_base_id    = aws_bedrockagent_knowledge_base.main.id

  data_source_configuration {
    type = "S3"

    s3_configuration {
      bucket_arn = var.document_bucket_arn
    }
  }

  vector_ingestion_configuration {
    chunking_configuration {
      chunking_strategy = var.kb_chunking_strategy

      dynamic "fixed_size_chunking_configuration" {
        for_each = var.kb_chunking_strategy == "FIXED_SIZE" ? [1] : []
        content {
          max_tokens         = var.kb_chunk_max_tokens
          overlap_percentage = var.kb_chunk_overlap_percentage
        }
      }
    }
  }
}

# --- OpenSearch Serverless Collection for KB vectors ---

resource "aws_opensearchserverless_security_policy" "kb_encryption" {
  name = "${var.name_prefix}-kb-enc-${var.suffix}"
  type = "encryption"

  policy = jsonencode({
    Rules = [
      {
        ResourceType = "collection"
        Resource     = ["collection/${var.name_prefix}-kb-${var.suffix}"]
      }
    ]
    AWSOwnedKey = true
  })
}

resource "aws_opensearchserverless_security_policy" "kb_network" {
  name = "${var.name_prefix}-kb-net-${var.suffix}"
  type = "network"

  policy = jsonencode([
    {
      Rules = [
        {
          ResourceType = "collection"
          Resource     = ["collection/${var.name_prefix}-kb-${var.suffix}"]
        },
        {
          ResourceType = "dashboard"
          Resource     = ["collection/${var.name_prefix}-kb-${var.suffix}"]
        }
      ]
      AllowFromPublic = true
    }
  ])
}

resource "aws_opensearchserverless_collection" "kb_vectors" {
  name = "${var.name_prefix}-kb-${var.suffix}"
  type = "VECTORSEARCH"

  depends_on = [
    aws_opensearchserverless_security_policy.kb_encryption,
    aws_opensearchserverless_security_policy.kb_network,
  ]
}

resource "aws_opensearchserverless_access_policy" "kb_data" {
  name = "${var.name_prefix}-kb-ap-${var.suffix}"
  type = "data"

  policy = jsonencode([
    {
      Rules = [
        {
          ResourceType = "index"
          Resource     = ["index/${var.name_prefix}-kb-${var.suffix}/*"]
          Permission = [
            "aoss:CreateIndex",
            "aoss:DeleteIndex",
            "aoss:UpdateIndex",
            "aoss:DescribeIndex",
            "aoss:ReadDocument",
            "aoss:WriteDocument",
          ]
        },
        {
          ResourceType = "collection"
          Resource     = ["collection/${var.name_prefix}-kb-${var.suffix}"]
          Permission = [
            "aoss:CreateCollectionItems",
            "aoss:DescribeCollectionItems",
            "aoss:UpdateCollectionItems",
          ]
        }
      ]
      Principal = [
        aws_iam_role.kb_role.arn,
        data.aws_caller_identity.current.arn,
      ]
    }
  ])
}

resource "aws_iam_role_policy" "kb_aoss_access" {
  name = "kb-aoss-access"
  role = aws_iam_role.kb_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "aoss:APIAccessAll"
        ]
        Resource = [
          aws_opensearchserverless_collection.kb_vectors.arn
        ]
      }
    ]
  })
}

# --- OpenSearch index creation via opensearch provider ---

terraform {
  required_providers {
    opensearch = {
      source  = "opensearch-project/opensearch"
      version = "~> 2.0"
    }
  }
}

provider "opensearch" {
  url                 = aws_opensearchserverless_collection.kb_vectors.collection_endpoint
  healthcheck         = false
  sign_aws_requests   = true
}

resource "opensearch_index" "kb_index" {
  name                           = "bedrock-knowledge-base-default-index"
  number_of_shards               = "2"
  number_of_replicas             = "0"
  index_knn                      = true
  index_knn_algo_param_ef_search = "512"
  force_destroy                  = true

  mappings = jsonencode({
    properties = {
      "bedrock-knowledge-base-default-vector" = {
        type      = "knn_vector"
        dimension = 1024
        method = {
          name       = "hnsw"
          engine     = "faiss"
          space_type = "l2"
          parameters = {
            ef_construction = 512
            m               = 16
          }
        }
      }
      "AMAZON_BEDROCK_TEXT_CHUNK" = {
        type = "text"
      }
      "AMAZON_BEDROCK_METADATA" = {
        type  = "text"
        index = false
      }
    }
  })

  depends_on = [
    aws_opensearchserverless_access_policy.kb_data,
  ]
}
