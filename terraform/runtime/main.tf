module "load_balancing" {
  source                = "../modules/load_balancing"
  services              = local.services
  health_paths          = var.health_paths
  target_group_health   = var.target_group_health
  vpc_id                = var.foundation.vpc_id
  public_subnet_ids     = var.foundation.public_subnet_ids
  alb_security_group_id = var.foundation.alb_security_group_id
}

module "ecs" {
  source                     = "../modules/ecs"
  services                   = local.services
  applications               = var.applications
  task_sizes                 = var.task_sizes
  desired_tasks_per_service  = var.desired_tasks_per_service
  service_names              = var.ecs_service_names
  health_check_grace_seconds = var.health_check_grace_seconds
  auth_access_token_ttl      = var.auth_access_token_ttl
  aws_region                 = var.aws_region
  execution_role_arns        = var.foundation.execution_role_arns
  repository_urls            = var.foundation.repository_urls
  secret_arns                = var.foundation.secret_arns
  log_group_names            = var.foundation.log_group_names
  public_subnet_ids          = var.foundation.public_subnet_ids
  app_security_group_ids     = var.foundation.app_security_group_ids
  target_group_arns          = module.load_balancing.target_group_arns

  # Wait for listener rules before attaching targets.
  depends_on = [module.load_balancing]
}
