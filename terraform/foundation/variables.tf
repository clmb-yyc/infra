variable "aws_region" {
  description = "Region containing clmb resources."
  type        = string
  default     = "ca-west-1"
}

variable "aws_account_id" {
  description = "Expected AWS account ID; prevents accidental use of another account."
  type        = string
  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "Supply your 12-digit AWS account ID."
  }
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "public_subnets" {
  description = "Exactly two public subnets in different AZs. Use actual CIDRs when importing."
  type = map(object({
    cidr                       = string
    az                         = string
    name                       = string
    map_public_ip_on_launch    = optional(bool, false)
    explicit_route_association = optional(bool, true)
  }))
  validation {
    condition     = length(var.public_subnets) == 2 && length(distinct([for s in values(var.public_subnets) : s.az])) == 2
    error_message = "Provide two public subnets in distinct AZs."
  }
}

variable "tester_ipv4_cidr" {
  description = "Public IPv4 of the machine running k6, in /32 form. Do not use a private IP."
  type        = string
  validation {
    condition     = can(cidrnetmask(var.tester_ipv4_cidr)) && endswith(var.tester_ipv4_cidr, "/32")
    error_message = "Provide a single IPv4 address in CIDR notation (x.x.x.x/32)."
  }
}

variable "secret_names" {
  description = "Secrets Manager names only. Never put actual secret values in Terraform."
  type = object({
    atelier = string
    auth    = string
    jwt     = string
  })
}

variable "github_oidc_subjects" {
  description = "Exact successful OIDC subject from each existing role's trust policy (main branch)."
  type = object({
    atelier = string
    auth    = string
  })
  validation {
    condition = alltrue([
      for k, v in var.github_oidc_subjects : can(regex("^repo:clmb-yyc(@[0-9]+)?/${k}(@[0-9]+)?:ref:refs/heads/main$", v))
    ])
    error_message = "Use exact repository-specific GitHub main-branch subjects, including numeric IDs if applicable."
  }
}

variable "log_retention_days" {
  type    = number
  default = 7
}

variable "security_group_descriptions" {
  description = "Match existing group descriptions exactly for import; changing a group description requires replacement."
  type = object({
    alb     = string
    atelier = string
    auth    = string
  })
  default = {
    alb     = "Allows HTTP from benchmark client"
    atelier = "Allows application traffic from ALB only"
    auth    = "Allows application traffic from ALB only"
  }
}
