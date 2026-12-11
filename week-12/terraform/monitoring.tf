# SNS notification topic
resource "aws_sns_topic" "alerts" {
  name = "${var.project_name}-alerts"
}

# Email subscription
resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

# High CPU utilization alarms
resource "aws_cloudwatch_metric_alarm" "ecs_cpu" {
  for_each = aws_ecs_service.propertylite

  alarm_name          = "${var.project_name}-${each.key}-high-cpu"
  alarm_description   = "ECS CPU utilization exceeds 70 percent"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ECS"
  period              = 60
  statistic           = "Average"
  threshold           = 70
  treat_missing_data  = "notBreaching"

  dimensions = {
    ClusterName = aws_ecs_cluster.propertylite.name
    ServiceName = each.value.name
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
  ok_actions    = [aws_sns_topic.alerts.arn]
}

# High memory utilization alarms
resource "aws_cloudwatch_metric_alarm" "ecs_memory" {
  for_each = aws_ecs_service.propertylite

  alarm_name          = "${var.project_name}-${each.key}-high-memory"
  alarm_description   = "ECS memory utilization exceeds 80 percent"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "MemoryUtilization"
  namespace           = "AWS/ECS"
  period              = 60
  statistic           = "Average"
  threshold           = 80
  treat_missing_data  = "notBreaching"

  dimensions = {
    ClusterName = aws_ecs_cluster.propertylite.name
    ServiceName = each.value.name
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# ALB server error alarm
resource "aws_cloudwatch_metric_alarm" "alb_errors" {
  alarm_name          = "${var.project_name}-alb-5xx"
  alarm_description   = "Application Load Balancer server errors"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "HTTPCode_ELB_5XX_Count"
  namespace           = "AWS/ApplicationELB"
  period              = 60
  statistic           = "Sum"
  threshold           = 5
  treat_missing_data  = "notBreaching"

  dimensions = {
    LoadBalancer = aws_lb.propertylite.arn_suffix
  }

  alarm_actions = [aws_sns_topic.alerts.arn]
}

# CloudWatch dashboard
resource "aws_cloudwatch_dashboard" "propertylite" {
  dashboard_name = "${var.project_name}-dashboard"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6

        properties = {
          title  = "ECS CPU Utilization"
          region = var.aws_region
          period = 60
          stat   = "Average"

          metrics = [
            for color, service in aws_ecs_service.propertylite :
            [
              "AWS/ECS",
              "CPUUtilization",
              "ClusterName",
              aws_ecs_cluster.propertylite.name,
              "ServiceName",
              service.name
            ]
          ]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6

        properties = {
          title  = "ECS Memory Utilization"
          region = var.aws_region
          period = 60
          stat   = "Average"

          metrics = [
            for color, service in aws_ecs_service.propertylite :
            [
              "AWS/ECS",
              "MemoryUtilization",
              "ClusterName",
              aws_ecs_cluster.propertylite.name,
              "ServiceName",
              service.name
            ]
          ]
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6

        properties = {
          title  = "ALB Request Count"
          region = var.aws_region
          period = 60
          stat   = "Sum"

          metrics = [[
            "AWS/ApplicationELB",
            "RequestCount",
            "LoadBalancer",
            aws_lb.propertylite.arn_suffix
          ]]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 6
        width  = 12
        height = 6

        properties = {
          title  = "Target Response Time"
          region = var.aws_region
          period = 60
          stat   = "Average"

          metrics = [[
            "AWS/ApplicationELB",
            "TargetResponseTime",
            "LoadBalancer",
            aws_lb.propertylite.arn_suffix
          ]]
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 12
        width  = 12
        height = 6

        properties = {
          title  = "Healthy Target Count"
          region = var.aws_region
          period = 60
          stat   = "Minimum"

          metrics = [
            for color, tg in aws_lb_target_group.propertylite :
            [
              "AWS/ApplicationELB",
              "HealthyHostCount",
              "TargetGroup",
              tg.arn_suffix,
              "LoadBalancer",
              aws_lb.propertylite.arn_suffix
            ]
          ]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 12
        width  = 12
        height = 6

        properties = {
          title  = "HTTP 5XX Errors"
          region = var.aws_region
          period = 60
          stat   = "Sum"

          metrics = [
            [
              "AWS/ApplicationELB",
              "HTTPCode_ELB_5XX_Count",
              "LoadBalancer",
              aws_lb.propertylite.arn_suffix
            ],
            [
              "AWS/ApplicationELB",
              "HTTPCode_Target_5XX_Count",
              "LoadBalancer",
              aws_lb.propertylite.arn_suffix
            ]
          ]
        }
      }
    ]
  })
}
