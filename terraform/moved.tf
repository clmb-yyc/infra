# State address migration from the original flat Terraform package.
# No effect for a new state or an import directly into module addresses.

moved {
  from = aws_vpc.clmb
  to   = module.networking.aws_vpc.clmb
}

moved {
  from = aws_internet_gateway.clmb
  to   = module.networking.aws_internet_gateway.clmb
}

moved {
  from = aws_subnet.public
  to   = module.networking.aws_subnet.public
}

moved {
  from = aws_route_table.public
  to   = module.networking.aws_route_table.public
}

moved {
  from = aws_route_table_association.public
  to   = module.networking.aws_route_table_association.public
}

moved {
  from = aws_security_group.alb
  to   = module.networking.aws_security_group.alb
}

moved {
  from = aws_security_group.app
  to   = module.networking.aws_security_group.app
}

moved {
  from = aws_ecr_repository.app
  to   = module.registry.aws_ecr_repository.app
}

moved {
  from = aws_secretsmanager_secret.app
  to   = module.secrets.aws_secretsmanager_secret.app
}

moved {
  from = aws_iam_role.execution
  to   = module.iam.aws_iam_role.execution
}

moved {
  from = aws_iam_role_policy_attachment.execution
  to   = module.iam.aws_iam_role_policy_attachment.execution
}

moved {
  from = aws_iam_role_policy.execution_secrets
  to   = module.iam.aws_iam_role_policy.execution_secrets
}

moved {
  from = aws_iam_openid_connect_provider.github
  to   = module.iam.aws_iam_openid_connect_provider.github
}

moved {
  from = aws_iam_role.ci
  to   = module.iam.aws_iam_role.ci
}

moved {
  from = aws_iam_role_policy.ci_push
  to   = module.iam.aws_iam_role_policy.ci_push
}

moved {
  from = aws_cloudwatch_log_group.app
  to   = module.observability.aws_cloudwatch_log_group.app
}

moved {
  from = aws_lb_target_group.app
  to   = module.load_balancing.aws_lb_target_group.app
}

moved {
  from = aws_lb.benchmark
  to   = module.load_balancing.aws_lb.benchmark
}

moved {
  from = aws_lb_listener.http
  to   = module.load_balancing.aws_lb_listener.http
}

moved {
  from = aws_lb_listener_rule.app
  to   = module.load_balancing.aws_lb_listener_rule.app
}

moved {
  from = aws_ecs_cluster.clmb
  to   = module.ecs.aws_ecs_cluster.clmb
}

moved {
  from = aws_ecs_cluster_capacity_providers.clmb
  to   = module.ecs.aws_ecs_cluster_capacity_providers.clmb
}

moved {
  from = aws_ecs_task_definition.app
  to   = module.ecs.aws_ecs_task_definition.app
}

moved {
  from = aws_ecs_service.app
  to   = module.ecs.aws_ecs_service.app
}
