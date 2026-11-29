output "task_definition_arns" {
  value = { for k, task in aws_ecs_task_definition.app : k => task.arn }
}
