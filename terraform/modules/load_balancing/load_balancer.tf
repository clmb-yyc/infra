resource "aws_lb_target_group" "app" {
  for_each = var.services

  name        = "clmb-${each.key}-tg"
  vpc_id      = var.vpc_id
  target_type = "ip"
  protocol    = "HTTP"
  port        = each.value.port

  health_check {
    enabled             = true
    protocol            = "HTTP"
    port                = "traffic-port"
    path                = var.health_paths[each.key]
    matcher             = var.target_group_health[each.key].matcher
    interval            = var.target_group_health[each.key].interval
    timeout             = var.target_group_health[each.key].timeout
    healthy_threshold   = var.target_group_health[each.key].healthy_threshold
    unhealthy_threshold = var.target_group_health[each.key].unhealthy_threshold
  }
}

# Shared HTTP ALB for the development environment.
resource "aws_lb" "benchmark" {
  name                       = "clmb-alb"
  internal                   = false
  load_balancer_type         = "application"
  ip_address_type            = "ipv4"
  subnets                    = var.public_subnet_ids
  security_groups            = [var.alb_security_group_id]
  enable_deletion_protection = false
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.benchmark.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "fixed-response"
    fixed_response {
      content_type = "text/plain"
      status_code  = "404"
      message_body = "Not Found"
    }
  }
}

resource "aws_lb_listener_rule" "app" {
  for_each = var.services

  listener_arn = aws_lb_listener.http.arn
  priority     = each.value.priority

  action {
    type             = "forward"
    order            = 1
    target_group_arn = aws_lb_target_group.app[each.key].arn

    forward {
      target_group {
        arn    = aws_lb_target_group.app[each.key].arn
        weight = 1
      }

      stickiness {
        enabled  = false
        duration = 3600
      }
    }
  }

  condition {
    path_pattern {
      values = [each.value.path]
    }
  }

  tags = { Name = "clmb-${each.key}-rule" }
}
