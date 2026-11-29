resource "aws_ecr_repository" "app" {
  for_each = var.services

  name                 = "clmb/${each.key}"
  image_tag_mutability = "IMMUTABLE"
  force_delete         = false

  encryption_configuration {
    encryption_type = "AES256"
  }

  # Prevent a mistaken Terraform teardown from removing persistent registries.
  lifecycle {
    prevent_destroy = true
  }
}

# Registry-level basic scanning and optional image lifecycle policies can be
# added after reviewing the existing registry configuration. Do not purge
# old tags until verifying which task revisions still depend on them.
