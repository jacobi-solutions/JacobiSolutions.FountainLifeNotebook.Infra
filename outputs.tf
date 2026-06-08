output "backend_ecr_repository_name" {
  value = aws_ecr_repository.backend.name
}

output "backend_ecr_repository_url" {
  value = aws_ecr_repository.backend.repository_url
}

output "backend_ecs_cluster_name" {
  value = aws_ecs_cluster.app.name
}

output "backend_ecs_service_name" {
  value = aws_ecs_service.backend.name
}

output "backend_task_definition_family" {
  value = aws_ecs_task_definition.backend.family
}

output "cloudfront_distribution_id" {
  value = aws_cloudfront_distribution.app.id
}

output "frontend_bucket_name" {
  value = aws_s3_bucket.frontend.bucket
}

output "frontend_url" {
  value = local.frontend_origin
}

output "cognito_authority" {
  value = local.cognito_authority
}

output "cognito_user_pool_id" {
  value = aws_cognito_user_pool.app.id
}

output "cognito_frontend_client_id" {
  value = aws_cognito_user_pool_client.frontend.id
}

output "cognito_hosted_ui_domain" {
  value = "https://${aws_cognito_user_pool_domain.app.domain}.auth.${var.aws_region}.amazoncognito.com"
}

output "documents_bucket_name" {
  value = aws_s3_bucket.documents.bucket
}

output "bedrock_knowledge_base_id" {
  value = aws_bedrockagent_knowledge_base.documents.id
}

output "bedrock_knowledge_base_data_source_id" {
  value = aws_bedrockagent_data_source.documents.data_source_id
}

output "bedrock_knowledge_base_opensearch_collection_endpoint" {
  value = aws_opensearchserverless_collection.bedrock_kb.collection_endpoint
}

output "bedrock_knowledge_base_vector_index_name" {
  value = var.bedrock_knowledge_base_vector_index_name
}

output "github_actions_role_arn" {
  value = aws_iam_role.github_actions_deploy.arn
}

output "mongodb_secret_name" {
  value = aws_secretsmanager_secret.mongodb_uri.name
}

output "monitoring_alert_topic_arn" {
  value = var.monitoring_enabled ? aws_sns_topic.monitoring_alerts[0].arn : null
}

output "monitoring_route53_health_check_ids" {
  value = var.monitoring_enabled ? {
    frontend   = aws_route53_health_check.frontend[0].id
    api_health = aws_route53_health_check.api_health[0].id
  } : null
}

output "github_backend_repository_variables" {
  value = {
    AWS_REGION                 = var.aws_region
    AWS_ROLE_TO_ASSUME         = aws_iam_role.github_actions_deploy.arn
    ECR_REPOSITORY             = aws_ecr_repository.backend.name
    ECS_CLUSTER                = aws_ecs_cluster.app.name
    ECS_SERVICE                = aws_ecs_service.backend.name
    ECS_TASK_DEFINITION_FAMILY = aws_ecs_task_definition.backend.family
    ECS_CONTAINER_NAME         = "api"
    ECS_DESIRED_COUNT          = "1"
    RETRIEVAL_PROVIDER         = "bedrock-kb"
  }
}

output "github_frontend_repository_variables" {
  value = {
    AWS_REGION                 = var.aws_region
    AWS_ROLE_TO_ASSUME         = aws_iam_role.github_actions_deploy.arn
    FRONTEND_BUCKET_NAME       = aws_s3_bucket.frontend.bucket
    CLOUDFRONT_DISTRIBUTION_ID = aws_cloudfront_distribution.app.id
    VITE_API_BASE_URL          = "/api"
    VITE_AUTH_MODE             = "cognito"
    VITE_COGNITO_AUTHORITY     = local.cognito_authority
    VITE_COGNITO_CLIENT_ID     = aws_cognito_user_pool_client.frontend.id
    VITE_COGNITO_REDIRECT_URI  = local.frontend_origin
  }
}
