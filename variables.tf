variable "aws_region" {
  description = "AWS region for regional resources. CloudFront remains global."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Short project name used in AWS resource names."
  type        = string
  default     = "fountain-life-notebook"
}

variable "environment" {
  description = "Deployment environment name."
  type        = string
  default     = "demo"
}

variable "owner_tag" {
  description = "Owner tag for cost allocation."
  type        = string
  default     = "jacobi-solutions"
}

variable "backend_image_tag" {
  description = "Initial backend image tag for the ECS task definition. GitHub deploys replace this."
  type        = string
  default     = "bootstrap"
}

variable "backend_desired_count" {
  description = "Number of backend ECS tasks to run. Keep 0 until the first backend image has been pushed."
  type        = number
  default     = 0
}

variable "backend_cpu" {
  description = "Fargate task CPU units."
  type        = number
  default     = 512
}

variable "backend_memory" {
  description = "Fargate task memory in MiB."
  type        = number
  default     = 1024
}

variable "cognito_domain_prefix" {
  description = "Globally unique Cognito hosted UI domain prefix."
  type        = string
}

variable "mongodb_database_name" {
  description = "Mongo database name used by the deployed backend."
  type        = string
  default     = "fountain-life-notebook"
}

variable "bedrock_model_id" {
  description = "Amazon Bedrock model ID used by the deployed backend."
  type        = string
  default     = "amazon.nova-lite-v1:0"

  validation {
    condition = (
      !strcontains(var.bedrock_model_id, "*") &&
      !startswith(var.bedrock_model_id, "arn:") &&
      can(regex("^[A-Za-z0-9._:-]+$", var.bedrock_model_id))
    )
    error_message = "bedrock_model_id must be a foundation model ID, not an ARN or wildcard."
  }
}

variable "bedrock_embedding_model_id" {
  description = "Amazon Bedrock embedding model ID used by the Knowledge Base."
  type        = string
  default     = "amazon.titan-embed-text-v2:0"

  validation {
    condition = (
      !strcontains(var.bedrock_embedding_model_id, "*") &&
      !startswith(var.bedrock_embedding_model_id, "arn:") &&
      can(regex("^[A-Za-z0-9._:-]+$", var.bedrock_embedding_model_id))
    )
    error_message = "bedrock_embedding_model_id must be a foundation model ID, not an ARN or wildcard."
  }
}

variable "bedrock_knowledge_base_vector_index_name" {
  description = "OpenSearch Serverless vector index name used by the Bedrock Knowledge Base. Must match the index created in the KB collection."
  type        = string
  default     = "bedrock-knowledge-base-default-index"

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,62}[a-z0-9]$", var.bedrock_knowledge_base_vector_index_name))
    error_message = "bedrock_knowledge_base_vector_index_name must be 3-64 lowercase alphanumeric or hyphen characters and start/end with alphanumeric."
  }
}

variable "additional_cognito_callback_urls" {
  description = "Extra Cognito callback URLs, for example a later custom frontend domain."
  type        = list(string)
  default     = []
}

variable "additional_cognito_logout_urls" {
  description = "Extra Cognito logout URLs, for example a later custom frontend domain."
  type        = list(string)
  default     = []
}

variable "github_repositories" {
  description = "GitHub repositories allowed to assume the deploy role through GitHub OIDC."
  type        = list(string)
  default = [
    "jacobi-solutions/JacobiSolutions.FountainLifeNotebook.Backend",
    "jacobi-solutions/jacobi-solutions.fountain-life-notebook.frontend"
  ]
}

variable "github_deploy_branch_refs" {
  description = "Branch names allowed to assume the GitHub Actions deploy role."
  type        = list(string)
  default     = ["main"]
}

variable "monitoring_enabled" {
  description = "Whether to create AWS-native uptime monitoring alarms and SNS notifications."
  type        = bool
  default     = false
}

variable "monitoring_notification_emails" {
  description = "Email addresses to subscribe to AWS monitoring alerts. Each address must confirm the SNS subscription email before alerts are delivered."
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for email in var.monitoring_notification_emails : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", email))
    ])
    error_message = "monitoring_notification_emails must contain valid email addresses."
  }
}

variable "monitoring_alertcheck_allowed_emails" {
  description = "Authenticated user email addresses allowed to trigger /api/alertcheck. Defaults to monitoring_notification_emails when empty."
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for email in var.monitoring_alertcheck_allowed_emails : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", email))
    ])
    error_message = "monitoring_alertcheck_allowed_emails must contain valid email addresses."
  }
}

variable "monitoring_route53_request_interval" {
  description = "Route 53 uptime check interval in seconds. AWS supports 10 or 30."
  type        = number
  default     = 30

  validation {
    condition     = contains([10, 30], var.monitoring_route53_request_interval)
    error_message = "monitoring_route53_request_interval must be 10 or 30."
  }
}

variable "monitoring_route53_failure_threshold" {
  description = "Number of consecutive Route 53 health check failures before AWS marks the endpoint unhealthy."
  type        = number
  default     = 3

  validation {
    condition     = var.monitoring_route53_failure_threshold >= 1 && var.monitoring_route53_failure_threshold <= 10
    error_message = "monitoring_route53_failure_threshold must be between 1 and 10."
  }
}
