module "networking" {
  source                      = "./modules/networking"
  services                    = local.services
  vpc_cidr                    = var.vpc_cidr
  public_subnets              = var.public_subnets
  tester_ipv4_cidr            = var.tester_ipv4_cidr
  security_group_descriptions = var.security_group_descriptions
}

module "registry" {
  source   = "./modules/registry"
  services = local.services
}

module "secrets" {
  source       = "./modules/secrets"
  secret_names = var.secret_names
}

module "iam" {
  source               = "./modules/iam"
  services             = local.services
  github_oidc_subjects = var.github_oidc_subjects
  secret_arns          = module.secrets.secret_arns
  repository_arns      = module.registry.repository_arns
}

module "observability" {
  source             = "./modules/observability"
  services           = local.services
  log_retention_days = var.log_retention_days
}

module "load_balancing" {
  source                = "./modules/load_balancing"
  services              = local.services
  benchmark_enabled     = var.benchmark_enabled
  health_paths          = var.health_paths
  target_group_health   = var.target_group_health
  vpc_id                = module.networking.vpc_id
  public_subnet_ids     = module.networking.public_subnet_ids
  alb_security_group_id = module.networking.alb_security_group_id
}

module "ecs" {
  source                     = "./modules/ecs"
  services                   = local.services
  benchmark_enabled          = var.benchmark_enabled
  applications               = var.applications
  task_sizes                 = var.task_sizes
  desired_tasks_per_service  = var.desired_tasks_per_service
  service_names              = var.ecs_service_names
  health_check_grace_seconds = var.health_check_grace_seconds
  auth_access_token_ttl      = var.auth_access_token_ttl
  aws_region                 = var.aws_region
  execution_role_arns        = module.iam.execution_role_arns
  repository_urls            = module.registry.repository_urls
  secret_arns                = module.secrets.secret_arns
  log_group_names            = module.observability.log_group_names
  public_subnet_ids          = module.networking.public_subnet_ids
  app_security_group_ids     = module.networking.app_security_group_ids
  target_group_arns          = module.load_balancing.target_group_arns

  # Wait for execution policies and listener rules, not just the output ARNs.
  depends_on = [module.iam, module.load_balancing]
}
