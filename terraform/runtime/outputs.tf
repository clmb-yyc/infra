output "benchmark_base_url" {
  description = "HTTP endpoint for the running benchmark environment."
  value       = module.load_balancing.benchmark_base_url
}

output "task_definition_arns" {
  value = module.ecs.task_definition_arns
}
