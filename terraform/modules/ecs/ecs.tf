resource "aws_ecs_cluster" "clmb" {
  name = "clmb-dev"

  configuration {
    execute_command_configuration {
      logging = "DEFAULT"
    }
  }

  setting {
    name  = "containerInsights"
    value = "disabled"
  }
}

# This cluster can use Fargate without creating any EC2 instances.
resource "aws_ecs_cluster_capacity_providers" "clmb" {
  cluster_name       = aws_ecs_cluster.clmb.name
  capacity_providers = ["FARGATE", "FARGATE_SPOT"]
}

resource "aws_ecs_task_definition" "app" {
  for_each = var.services

  family                   = "clmb-${each.key}"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = tostring(var.task_sizes[each.key].cpu)
  memory                   = tostring(var.task_sizes[each.key].memory)
  execution_role_arn       = var.execution_role_arns[each.key]
  enable_fault_injection   = false

  ephemeral_storage {
    size_in_gib = 21
  }

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }

  container_definitions = jsonencode([{
    name             = each.key
    image            = "${var.repository_urls[each.key]}${startswith(var.applications[each.key].image_ref, "sha256:") ? "@" : ":"}${var.applications[each.key].image_ref}"
    essential        = true
    environmentFiles = []
    mountPoints      = []
    systemControls   = []
    ulimits          = []
    volumesFrom      = []
    portMappings = [{
      name          = "${each.key}-http"
      containerPort = each.value.port
      hostPort      = each.value.port
      protocol      = "tcp"
      appProtocol   = "http"
    }]
    environment = concat(
      [{
        name  = "${each.value.prefix}_DB_URL"
        value = var.applications[each.key].db_url
      }],
      each.key == "auth" ? [{ name = "AUTH_PORT", value = tostring(each.value.port) }] : [],
      # Omit unset values to retain application defaults and match console revisions
      # that did not explicitly set these variables.
      [
        for name, value in {
          ("${each.value.prefix}_METRICS_LOGGING_ENABLED") = tostring(var.applications[each.key].metrics_logging_enabled)
          SPRING_DATASOURCE_HIKARI_MAXIMUMPOOLSIZE         = tostring(var.applications[each.key].hikari_maximum_pool_size)
          SERVER_TOMCAT_THREADS_MAX                        = tostring(var.applications[each.key].tomcat_max_threads)
        } : { name = name, value = value } if value != null
      ],
      each.key == "auth" && var.auth_access_token_ttl != null ? [
        { name = "AUTH_ACCESS_TOKEN_TTL", value = var.auth_access_token_ttl }
      ] : []
    )
    secrets = [
      { name = "${each.value.prefix}_DB_USER", valueFrom = "${var.secret_arns[each.key]}:username::" },
      { name = "${each.value.prefix}_DB_PASSWORD", valueFrom = "${var.secret_arns[each.key]}:password::" },
      { name = "${each.value.prefix}_JWT_SECRET", valueFrom = "${var.secret_arns["jwt"]}:secret::" }
    ]
    logConfiguration = {
      logDriver     = "awslogs"
      secretOptions = []
      options = {
        awslogs-group         = var.log_group_names[each.key]
        awslogs-region        = var.aws_region
        awslogs-stream-prefix = "ecs"
      }
    }
  }])

  lifecycle {
    # AWS task definition reads do not include this provider deletion option.
    ignore_changes = [skip_destroy]
  }
}

resource "aws_ecs_service" "app" {
  for_each = var.services

  name                               = var.service_names[each.key]
  cluster                            = aws_ecs_cluster.clmb.arn
  task_definition                    = "${aws_ecs_task_definition.app[each.key].family}:${aws_ecs_task_definition.app[each.key].revision}"
  launch_type                        = "FARGATE"
  platform_version                   = "LATEST"
  scheduling_strategy                = "REPLICA"
  desired_count                      = var.desired_tasks_per_service
  availability_zone_rebalancing      = "ENABLED"
  health_check_grace_period_seconds  = var.health_check_grace_seconds[each.key]
  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200
  enable_execute_command             = false
  enable_ecs_managed_tags            = true
  wait_for_steady_state              = true

  lifecycle {
    # AWS service reads do not include this provider wait option.
    ignore_changes = [wait_for_steady_state]
  }

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  network_configuration {
    subnets          = var.public_subnet_ids
    security_groups  = [var.app_security_group_ids[each.key]]
    assign_public_ip = true
  }

  load_balancer {
    target_group_arn = var.target_group_arns[each.key]
    container_name   = each.key
    container_port   = each.value.port
  }

  # The runtime root also waits for ALB listener rules.
  depends_on = [aws_ecs_cluster_capacity_providers.clmb]
}
