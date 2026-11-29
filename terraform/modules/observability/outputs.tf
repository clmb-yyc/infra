output "log_group_names" {
  value = { for k, group in aws_cloudwatch_log_group.app : k => group.name }
}
