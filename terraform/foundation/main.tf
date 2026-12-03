module "networking" {
  source                      = "../modules/networking"
  services                    = local.services
  vpc_cidr                    = var.vpc_cidr
  public_subnets              = var.public_subnets
  tester_ipv4_cidr            = var.tester_ipv4_cidr
  security_group_descriptions = var.security_group_descriptions
}

module "registry" {
  source   = "../modules/registry"
  services = local.services
}

module "secrets" {
  source       = "../modules/secrets"
  secret_names = var.secret_names
}

module "iam" {
  source               = "../modules/iam"
  services             = local.services
  github_oidc_subjects = var.github_oidc_subjects
  secret_arns          = module.secrets.secret_arns
  repository_arns      = module.registry.repository_arns
}

module "observability" {
  source             = "../modules/observability"
  services           = local.services
  log_retention_days = var.log_retention_days
}
