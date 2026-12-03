output "github_actions_variables" {
  description = "Copy these into the corresponding GitHub repository's Actions variables."
  value = {
    for k in keys(local.services) : k => {
      AWS_REGION     = var.aws_region
      AWS_ROLE_ARN   = module.iam.ci_role_arns[k]
      ECR_REPOSITORY = module.registry.repository_names[k]
    }
  }
}

output "ecr_repository_urls" {
  value = module.registry.repository_urls
}

output "secret_arns" {
  description = "Identifiers only, not secret values. Keep environment-specific outputs private."
  value       = module.secrets.secret_arns
}

output "runtime_inputs" {
  description = "Write the JSON for this output to runtime/foundation.auto.tfvars.json. It contains resource identifiers only."
  value = {
    aws_region     = var.aws_region
    aws_account_id = var.aws_account_id
    foundation = {
      vpc_id                 = module.networking.vpc_id
      public_subnet_ids      = module.networking.public_subnet_ids
      alb_security_group_id  = module.networking.alb_security_group_id
      app_security_group_ids = module.networking.app_security_group_ids
      execution_role_arns    = module.iam.execution_role_arns
      repository_urls        = module.registry.repository_urls
      secret_arns            = module.secrets.secret_arns
      log_group_names        = module.observability.log_group_names
    }
  }
}
