data "aws_caller_identity" "current" {}

data "aws_cloudfront_cache_policy" "caching_disabled" {
  name = "Managed-CachingDisabled"
}

data "aws_cloudfront_cache_policy" "caching_optimized" {
  name = "Managed-CachingOptimized"
}

data "aws_cloudfront_origin_request_policy" "all_viewer_except_host_header" {
  name = "Managed-AllViewerExceptHostHeader"
}

data "aws_ec2_managed_prefix_list" "cloudfront_origin_facing" {
  name = "com.amazonaws.global.cloudfront.origin-facing"
}

data "tls_certificate" "github_actions" {
  url = "https://token.actions.githubusercontent.com"
}

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  cloudfront_frontend_origin_id = "frontend-s3"
  cloudfront_backend_origin_id  = "backend-alb"

  frontend_origin         = "https://${aws_cloudfront_distribution.app.domain_name}"
  cognito_authority       = "https://cognito-idp.${var.aws_region}.amazonaws.com/${aws_cognito_user_pool.app.id}"
  backend_ecs_service_arn = "arn:aws:ecs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:service/${aws_ecs_cluster.app.name}/${aws_ecs_service.backend.name}"
  bedrock_generation_model_arn = (
    "arn:aws:bedrock:${var.aws_region}::foundation-model/${var.bedrock_model_id}"
  )
  bedrock_embedding_model_arn = (
    "arn:aws:bedrock:${var.aws_region}::foundation-model/${var.bedrock_embedding_model_id}"
  )
  bedrock_kb_collection_base   = replace(lower(replace("${local.name_prefix}-kb", "_", "-")), "/[^a-z0-9-]/", "-")
  bedrock_kb_collection_prefix = trimsuffix(substr(local.bedrock_kb_collection_base, 0, 25), "-")
  bedrock_kb_collection_name   = "${local.bedrock_kb_collection_prefix}-${substr(sha1(local.name_prefix), 0, 6)}"
  bedrock_kb_policy_prefix     = trimsuffix(substr(local.bedrock_kb_collection_base, 0, 20), "-")
  bedrock_kb_policy_name_base  = "${local.bedrock_kb_policy_prefix}-${substr(sha1(local.name_prefix), 0, 6)}"
  bedrock_kb_vector_field      = "bedrock-knowledge-base-vector"
  bedrock_kb_text_field        = "AMAZON_BEDROCK_TEXT_CHUNK"
  bedrock_kb_metadata_field    = "AMAZON_BEDROCK_METADATA"

  github_oidc_subjects = flatten([
    for repository in var.github_repositories : [
      for branch_ref in var.github_deploy_branch_refs : "repo:${repository}:ref:refs/heads/${branch_ref}"
    ]
  ])

  tags = {
    Application = "FountainLifeNotebook"
    Environment = var.environment
    ManagedBy   = "Terraform"
    Owner       = var.owner_tag
  }
}
