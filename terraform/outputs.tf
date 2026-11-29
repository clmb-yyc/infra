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

output "benchmark_base_url" {
  description = "HTTP endpoint for synthetic k6 tests only. Null while disabled."
  value       = module.load_balancing.benchmark_base_url
}

output "task_definition_arns" {
  value = module.ecs.task_definition_arns
}
