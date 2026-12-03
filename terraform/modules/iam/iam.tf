resource "aws_iam_role" "execution" {
  for_each = var.services

  name        = "clmb-${each.key}-execution-role"
  description = "Allows ECS to pull ${title(each.key)} container images from ECR, publish logs to CloudWatch, and retrieve ${title(each.key)} database credentials and the shared JWT secret from Secrets Manager."
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "execution" {
  for_each = var.services

  role       = aws_iam_role.execution[each.key].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role_policy" "execution_secrets" {
  for_each = var.services

  name = "clmb-${each.key}-secrets-access"
  role = aws_iam_role.execution[each.key].name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = "secretsmanager:GetSecretValue"
      Resource = [
        var.secret_arns[each.key],
        var.secret_arns["jwt"]
      ]
    }]
  })
}

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]

  # AWS retrieves the certificate thumbprint when omitted.
  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_iam_role" "ci" {
  for_each = var.services

  name = "clmb-${each.key}-ci-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRoleWithWebIdentity"
      Principal = { Federated = aws_iam_openid_connect_provider.github.arn }
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
        }
        StringLike = {
          "token.actions.githubusercontent.com:sub" = var.github_oidc_subjects[each.key]
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "ci_push" {
  for_each = var.services

  name = "clmb-${each.key}-ecr-push"
  role = aws_iam_role.ci[each.key].name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage",
          "ecr:BatchGetImage"
        ]
        Resource = var.repository_arns[each.key]
      }
    ]
  })
}

# CI publishes images only. It cannot register ECS task definitions, pass IAM
# roles or update ECS services. Add CD permissions separately when implementing CD.
