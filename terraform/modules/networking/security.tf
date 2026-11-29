# Inline rules are intentional: import each existing SG with its rules.
# Do not mix these with standalone SG-rule resources for the same groups.
resource "aws_security_group" "alb" {
  name        = "clmb-alb-sg"
  description = var.security_group_descriptions.alb
  vpc_id      = aws_vpc.clmb.id

  ingress {
    description = "k6 benchmark client"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.tester_ipv4_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "clmb-alb-sg" }
}

resource "aws_security_group" "app" {
  for_each = var.services

  name        = "clmb-${each.key}-sg"
  description = var.security_group_descriptions[each.key]
  vpc_id      = aws_vpc.clmb.id

  ingress {
    description     = "ALB to application"
    from_port       = each.value.port
    to_port         = each.value.port
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "clmb-${each.key}-sg" }
}
