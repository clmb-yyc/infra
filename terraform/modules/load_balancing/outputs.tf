output "target_group_arns" {
  value = { for k, group in aws_lb_target_group.app : k => group.arn }
}

output "benchmark_base_url" {
  value = "http://${aws_lb.benchmark.dns_name}"
}
