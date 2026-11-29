resource "aws_secretsmanager_secret" "app" {
  for_each = var.secret_names

  name                    = each.value
  recovery_window_in_days = 30

  lifecycle {
    prevent_destroy = true
  }
}

# Intentionally NO aws_secretsmanager_secret_version resources or secret-value
# data sources. Set values manually in Secrets Manager (or a separate secured
# provisioning workflow) so plaintext credentials never enter Terraform state.
