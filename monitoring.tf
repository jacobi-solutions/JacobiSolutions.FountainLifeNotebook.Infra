locals {
  monitoring_alarm_actions = var.monitoring_enabled ? [aws_sns_topic.monitoring_alerts[0].arn] : []
}

resource "aws_sns_topic" "monitoring_alerts" {
  count = var.monitoring_enabled ? 1 : 0

  provider = aws.us_east_1
  name     = "${local.name_prefix}-monitoring-alerts"
}

resource "aws_sns_topic_subscription" "monitoring_alert_emails" {
  for_each = var.monitoring_enabled ? toset(var.monitoring_notification_emails) : []

  provider  = aws.us_east_1
  topic_arn = aws_sns_topic.monitoring_alerts[0].arn
  protocol  = "email"
  endpoint  = each.value
}

resource "aws_iam_role_policy" "ecs_task_monitoring_alerts" {
  count = var.monitoring_enabled ? 1 : 0

  name = "${local.name_prefix}-monitoring-alerts"
  role = aws_iam_role.ecs_task.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "sns:Publish"
        Resource = aws_sns_topic.monitoring_alerts[0].arn
      }
    ]
  })
}

resource "aws_route53_health_check" "frontend" {
  count = var.monitoring_enabled ? 1 : 0

  fqdn              = aws_cloudfront_distribution.app.domain_name
  port              = 443
  type              = "HTTPS"
  resource_path     = "/"
  request_interval  = var.monitoring_route53_request_interval
  failure_threshold = var.monitoring_route53_failure_threshold
  measure_latency   = true
  enable_sni        = true

  tags = {
    Name = "${local.name_prefix}-frontend"
  }
}

resource "aws_route53_health_check" "api_health" {
  count = var.monitoring_enabled ? 1 : 0

  fqdn              = aws_cloudfront_distribution.app.domain_name
  port              = 443
  type              = "HTTPS_STR_MATCH"
  resource_path     = "/api/health"
  search_string     = "\"status\":\"ok\""
  request_interval  = var.monitoring_route53_request_interval
  failure_threshold = var.monitoring_route53_failure_threshold
  measure_latency   = true
  enable_sni        = true

  tags = {
    Name = "${local.name_prefix}-api-health"
  }
}

resource "aws_cloudwatch_metric_alarm" "frontend_health_check_failed" {
  count = var.monitoring_enabled ? 1 : 0

  provider            = aws.us_east_1
  alarm_name          = "${local.name_prefix}-frontend-health-check-failed"
  alarm_description   = "Alerts when Route 53 health checks cannot reach the CloudFront frontend."
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  metric_name         = "HealthCheckStatus"
  namespace           = "AWS/Route53"
  period              = 60
  statistic           = "Minimum"
  threshold           = 1
  treat_missing_data  = "breaching"
  alarm_actions       = local.monitoring_alarm_actions
  ok_actions          = local.monitoring_alarm_actions

  dimensions = {
    HealthCheckId = aws_route53_health_check.frontend[0].id
  }
}

resource "aws_cloudwatch_metric_alarm" "api_health_check_failed" {
  count = var.monitoring_enabled ? 1 : 0

  provider            = aws.us_east_1
  alarm_name          = "${local.name_prefix}-api-health-check-failed"
  alarm_description   = "Alerts when Route 53 health checks cannot reach /api/health through CloudFront."
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 1
  datapoints_to_alarm = 1
  metric_name         = "HealthCheckStatus"
  namespace           = "AWS/Route53"
  period              = 60
  statistic           = "Minimum"
  threshold           = 1
  treat_missing_data  = "breaching"
  alarm_actions       = local.monitoring_alarm_actions
  ok_actions          = local.monitoring_alarm_actions

  dimensions = {
    HealthCheckId = aws_route53_health_check.api_health[0].id
  }
}

resource "aws_cloudwatch_metric_alarm" "backend_unhealthy_targets" {
  count = var.monitoring_enabled ? 1 : 0

  alarm_name          = "${local.name_prefix}-backend-unhealthy-targets"
  alarm_description   = "Alerts when the backend ALB has unhealthy ECS targets."
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 2
  datapoints_to_alarm = 1
  metric_name         = "UnHealthyHostCount"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Maximum"
  threshold           = 1
  treat_missing_data  = "breaching"
  alarm_actions       = local.monitoring_alarm_actions
  ok_actions          = local.monitoring_alarm_actions

  dimensions = {
    LoadBalancer = aws_lb.backend.arn_suffix
    TargetGroup  = aws_lb_target_group.backend.arn_suffix
  }
}
