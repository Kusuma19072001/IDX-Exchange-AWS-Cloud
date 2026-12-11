# ECS Cluster
resource "aws_ecs_cluster" "propertylite" {
  name = "${var.project_name}-cluster"
}

# CloudWatch container logs
resource "aws_cloudwatch_log_group" "propertylite" {
  name              = "/ecs/${var.project_name}"
  retention_in_days = 7
}

# ECS Fargate task definition
resource "aws_ecs_task_definition" "propertylite" {
  family                   = var.project_name
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"

  cpu    = "256"
  memory = "512"

  execution_role_arn = aws_iam_role.ecs_execution.arn
  task_role_arn      = aws_iam_role.ecs_task.arn

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }

  container_definitions = jsonencode([{
    name      = "propertylite"
    image     = "${aws_ecr_repository.propertylite.repository_url}:${var.image_tag}"
    essential = true

    portMappings = [{
      containerPort = var.container_port
      hostPort      = var.container_port
      protocol      = "tcp"
    }]

    environment = [
      {
        name  = "AWS_REGION"
        value = var.aws_region
      },
      {
        name  = "DYNAMODB_TABLE"
        value = aws_dynamodb_table.properties.name
      }
    ]

    logConfiguration = {
      logDriver = "awslogs"

      options = {
        "awslogs-group"         = aws_cloudwatch_log_group.propertylite.name
        "awslogs-region"        = var.aws_region
        "awslogs-stream-prefix" = "ecs"
      }
    }
  }])
}

# Blue and Green ECS services
resource "aws_ecs_service" "propertylite" {
  for_each = {
    blue  = var.blue_desired_count
    green = var.green_desired_count
  }

  name            = "${var.project_name}-${each.key}"
  cluster         = aws_ecs_cluster.propertylite.id
  task_definition = aws_ecs_task_definition.propertylite.arn
  desired_count   = each.value
  launch_type     = "FARGATE"

  health_check_grace_period_seconds = 60

  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  network_configuration {
    subnets          = module.vpc.private_subnets
    security_groups  = [aws_security_group.ecs.id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.propertylite[each.key].arn
    container_name   = "propertylite"
    container_port   = var.container_port
  }

  lifecycle {
    ignore_changes = [
      task_definition,
      desired_count
    ]
  }

  depends_on = [
    aws_lb_listener.http,
    aws_iam_role_policy_attachment.ecs_execution,
    aws_iam_role_policy.dynamodb_read,
    module.vpc
  ]
}
