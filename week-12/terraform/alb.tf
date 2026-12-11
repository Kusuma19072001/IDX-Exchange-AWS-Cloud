# Application Load Balancer
resource "aws_lb" "propertylite" {
  name               = "${var.project_name}-alb"
  internal           = false
  load_balancer_type = "application"

  security_groups = [
    aws_security_group.alb.id
  ]

  subnets = module.vpc.public_subnets

  enable_deletion_protection = false
  drop_invalid_header_fields = true
}

# Blue and Green target groups
resource "aws_lb_target_group" "propertylite" {
  for_each = toset(["blue", "green"])

  name        = "${var.project_name}-${each.key}"
  port        = var.container_port
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = module.vpc.vpc_id

  deregistration_delay = 30

  health_check {
    enabled             = true
    path                = "/health"
    protocol            = "HTTP"
    port                = "traffic-port"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
}

# Production HTTP listener
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.propertylite.arn
  port              = 80
  protocol          = "HTTP"

  lifecycle {
    ignore_changes = [default_action]
  }

  default_action {
    type = "forward"

    forward {
      target_group {
        arn    = aws_lb_target_group.propertylite["blue"].arn
        weight = 100
      }

      target_group {
        arn    = aws_lb_target_group.propertylite["green"].arn
        weight = 0
      }
    }
  }
}

# Independent candidate validation listener
resource "aws_lb_listener" "candidate" {
  load_balancer_arn = aws_lb.propertylite.arn
  port              = 8081
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.propertylite["green"].arn
  }

  lifecycle {
    ignore_changes = [default_action]
  }
}
