resource "aws_opensearchserverless_security_policy" "bedrock_kb_encryption" {
  name = "${local.bedrock_kb_policy_name_base}-enc"
  type = "encryption"

  policy = jsonencode({
    Rules = [
      {
        Resource = [
          "collection/${local.bedrock_kb_collection_name}"
        ]
        ResourceType = "collection"
      }
    ]
    AWSOwnedKey = true
  })
}

resource "aws_opensearchserverless_security_policy" "bedrock_kb_network" {
  name = "${local.bedrock_kb_policy_name_base}-net"
  type = "network"

  policy = jsonencode([
    {
      Rules = [
        {
          Resource = [
            "collection/${local.bedrock_kb_collection_name}"
          ]
          ResourceType = "collection"
        }
      ]
      # Demo-only network posture. Replace with VPC endpoint access before real data use.
      AllowFromPublic = true
    }
  ])

  lifecycle {
    precondition {
      condition     = contains(["demo", "dev", "development", "local"], lower(var.environment))
      error_message = "The Bedrock Knowledge Base OpenSearch Serverless collection is public for demo use only. Configure private VPC endpoint access before using a non-demo environment."
    }
  }
}

resource "aws_opensearchserverless_collection" "bedrock_kb" {
  name        = local.bedrock_kb_collection_name
  description = "Vector store for Fountain Life Notebook Bedrock Knowledge Base."
  type        = "VECTORSEARCH"

  lifecycle {
    precondition {
      condition     = contains(["demo", "dev", "development", "local"], lower(var.environment))
      error_message = "The Bedrock Knowledge Base OpenSearch Serverless collection is public for demo use only. Configure private VPC endpoint access before using a non-demo environment."
    }
  }

  depends_on = [
    aws_opensearchserverless_security_policy.bedrock_kb_encryption,
    aws_opensearchserverless_security_policy.bedrock_kb_network
  ]
}

resource "aws_iam_role" "bedrock_knowledge_base" {
  name = "AmazonBedrockExecutionRoleForKnowledgeBase_${substr(replace(local.name_prefix, "-", ""), 0, 20)}"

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
            "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          }
          ArnLike = {
            "aws:SourceArn" = "arn:aws:bedrock:${var.aws_region}:${data.aws_caller_identity.current.account_id}:knowledge-base/*"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "bedrock_knowledge_base" {
  name = "${local.name_prefix}-kb"
  role = aws_iam_role.bedrock_knowledge_base.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "bedrock:InvokeModel"
        ]
        Resource = local.bedrock_embedding_model_arn
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject"
        ]
        Resource = "${aws_s3_bucket.documents.arn}/*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket"
        ]
        Resource = aws_s3_bucket.documents.arn
      },
      {
        Effect = "Allow"
        Action = [
          "aoss:APIAccessAll"
        ]
        Resource = aws_opensearchserverless_collection.bedrock_kb.arn
      }
    ]
  })
}

resource "aws_opensearchserverless_access_policy" "bedrock_kb" {
  name = "${local.bedrock_kb_policy_name_base}-data"
  type = "data"

  policy = jsonencode([
    {
      Rules = [
        {
          Resource = [
            "collection/${local.bedrock_kb_collection_name}"
          ]
          ResourceType = "collection"
          Permission = [
            "aoss:CreateCollectionItems",
            "aoss:DeleteCollectionItems",
            "aoss:DescribeCollectionItems",
            "aoss:UpdateCollectionItems"
          ]
        },
        {
          Resource = [
            "index/${local.bedrock_kb_collection_name}/*"
          ]
          ResourceType = "index"
          Permission = [
            "aoss:CreateIndex",
            "aoss:DeleteIndex",
            "aoss:DescribeIndex",
            "aoss:ReadDocument",
            "aoss:UpdateIndex",
            "aoss:WriteDocument"
          ]
        }
      ]
      Principal = [
        aws_iam_role.bedrock_knowledge_base.arn,
        data.aws_caller_identity.current.arn
      ]
    }
  ])
}

resource "aws_bedrockagent_knowledge_base" "documents" {
  name     = "${local.name_prefix}-documents"
  role_arn = aws_iam_role.bedrock_knowledge_base.arn

  knowledge_base_configuration {
    type = "VECTOR"

    vector_knowledge_base_configuration {
      embedding_model_arn = local.bedrock_embedding_model_arn
    }
  }

  storage_configuration {
    type = "OPENSEARCH_SERVERLESS"

    opensearch_serverless_configuration {
      collection_arn    = aws_opensearchserverless_collection.bedrock_kb.arn
      vector_index_name = var.bedrock_knowledge_base_vector_index_name

      field_mapping {
        metadata_field = local.bedrock_kb_metadata_field
        text_field     = local.bedrock_kb_text_field
        vector_field   = local.bedrock_kb_vector_field
      }
    }
  }

  depends_on = [
    aws_iam_role_policy.bedrock_knowledge_base,
    aws_opensearchserverless_access_policy.bedrock_kb
  ]
}

resource "aws_bedrockagent_data_source" "documents" {
  knowledge_base_id = aws_bedrockagent_knowledge_base.documents.id
  name              = "${local.name_prefix}-documents"

  data_source_configuration {
    type = "S3"

    s3_configuration {
      bucket_arn = aws_s3_bucket.documents.arn
    }
  }

  vector_ingestion_configuration {
    chunking_configuration {
      chunking_strategy = "FIXED_SIZE"

      fixed_size_chunking_configuration {
        max_tokens         = 512
        overlap_percentage = 20
      }
    }
  }
}
