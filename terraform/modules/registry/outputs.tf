output "repository_urls" {
  value = { for k, repo in aws_ecr_repository.app : k => repo.repository_url }
}

output "repository_arns" {
  value = { for k, repo in aws_ecr_repository.app : k => repo.arn }
}

output "repository_names" {
  value = { for k, repo in aws_ecr_repository.app : k => repo.name }
}
