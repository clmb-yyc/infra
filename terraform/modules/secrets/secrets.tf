locals {
  descriptions = {
    atelier = "Access to Neon database for clmb project's Atelier service"
    auth    = "Access to clmb project's Auth service database"
    jwt     = "Shared HS256 JWT signing and verification key for Auth and Atelier"
  }
}

resource "aws_secretsmanager_secret" "app" {
  for_each = var.secret_names

  name                    = each.value
  description             = local.descriptions[each.key]
  recovery_window_in_days = 30

  lifecycle {
    prevent_destroy = true
    # These provider options govern replication and deletion and are absent on import.
    ignore_changes = [force_overwrite_replica_secret, recovery_window_in_days]
  }
}

# Intentionally NO aws_secretsmanager_secret_version resources or secret-value
# data sources. Set values manually in Secrets Manager (or a separate secured
# provisioning workflow) so plaintext credentials never enter Terraform state.
