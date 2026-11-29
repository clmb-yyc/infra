resource "aws_cloudwatch_log_group" "app" {
  for_each = var.services

  name              = "/ecs/clmb-${each.key}"
  retention_in_days = var.log_retention_days
}
