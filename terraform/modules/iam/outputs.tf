output "execution_role_arns" {
  value = { for k, role in aws_iam_role.execution : k => role.arn }
}

output "ci_role_arns" {
  value = { for k, role in aws_iam_role.ci : k => role.arn }
}
