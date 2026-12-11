output "vpc_id" {
  value = module.vpc.vpc_id
}

output "public_subnets" {
  value = module.vpc.public_subnets
}

output "private_subnets" {
  value = module.vpc.private_subnets
}

output "dynamodb_table_name" {
  value = aws_dynamodb_table.properties.name
}

output "ecr_repository_url" {
  value = aws_ecr_repository.propertylite.repository_url
}

output "ecs_execution_role_arn" {
  value = aws_iam_role.ecs_execution.arn
}

output "ecs_task_role_arn" {
  value = aws_iam_role.ecs_task.arn
}

output "alb_dns_name" {
  value = aws_lb.propertylite.dns_name
}

output "application_url" {
  value = "http://${aws_lb.propertylite.dns_name}"
}

output "blue_target_group_arn" {
  value = aws_lb_target_group.propertylite["blue"].arn
}

output "green_target_group_arn" {
  value = aws_lb_target_group.propertylite["green"].arn
}

output "alb_listener_arn" {
  value = aws_lb_listener.http.arn
}

output "ecs_cluster_name" {
  value = aws_ecs_cluster.propertylite.name
}

output "blue_service_name" {
  value = aws_ecs_service.propertylite["blue"].name
}

output "green_service_name" {
  value = aws_ecs_service.propertylite["green"].name
}

output "task_definition_arn" {
  value = aws_ecs_task_definition.propertylite.arn
}

output "cloudwatch_log_group" {
  value = aws_cloudwatch_log_group.propertylite.name
}

output "cloudwatch_dashboard_name" {
  value = aws_cloudwatch_dashboard.propertylite.dashboard_name
}

output "sns_topic_arn" {
  value = aws_sns_topic.alerts.arn
}

output "github_deploy_role_arn" {
  value = aws_iam_role.github_deploy.arn
}

output "candidate_listener_arn" {
  value = aws_lb_listener.candidate.arn
}

output "candidate_test_url" {
  value = "http://${aws_lb.propertylite.dns_name}:8081"
}
