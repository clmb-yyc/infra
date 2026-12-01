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

variable "health_paths" {
  description = "Actual unauthenticated health endpoints implemented by each backend."
  type = object({
    atelier = string
    auth    = string
  })
  default = {
    atelier = "/health"
    auth    = "/health"
  }
  validation {
    condition     = alltrue([for p in values(var.health_paths) : startswith(p, "/") && length(p) > 1])
    error_message = "Set each actual health endpoint path, starting with /."
  }
}

variable "target_group_health" {
  description = "Per-service HTTP health check settings. Defaults reflect the previous Terraform settings, pending console verification."
  type = map(object({
    matcher             = optional(string, "200")
    interval            = optional(number, 30)
    timeout             = optional(number, 5)
    healthy_threshold   = optional(number, 5)
    unhealthy_threshold = optional(number, 2)
  }))
  default = { atelier = {}, auth = {} }
  validation {
    condition     = toset(keys(var.target_group_health)) == toset(["atelier", "auth"])
    error_message = "Provide both atelier and auth entries. Use {} to retain the defaults for either service."
  }
}

variable "benchmark_enabled" {
  description = "True creates the billable ALB and ECS services; false removes those managed resources."
  type        = bool
  default     = false
}

variable "applications" {
  description = "Runtime settings for each application. Supply real values before enabling benchmarks. No passwords."
  type = map(object({
    image_tag               = string
    db_host                 = string
    db_name                 = string
    metrics_logging_enabled = optional(bool)
  }))
  default = {}
  validation {
    condition     = alltrue([for k, a in var.applications : contains(["auth", "atelier"], k) && length(a.image_tag) > 0 && a.image_tag != "latest" && can(regex("^[A-Za-z0-9.-]+$", a.db_host)) && can(regex("^[A-Za-z0-9_-]+$", a.db_name))])
    error_message = "Use an immutable ECR tag, bare database hostname and database name."
  }
}

variable "task_sizes" {
  description = "Fargate sizing by service. CPU is in ECS units and memory is in MiB."
  type = object({
    atelier = object({ cpu = number, memory = number })
    auth    = object({ cpu = number, memory = number })
  })
  default = {
    atelier = { cpu = 512, memory = 1024 }
    auth    = { cpu = 1024, memory = 2048 }
  }
}

variable "ecs_service_names" {
  description = "Actual ECS service names. Verify the recreated Atelier service before import."
  type        = object({ atelier = string, auth = string })
  default = {
    atelier = "clmb-atelier-service"
    auth    = "clmb-auth-service"
  }
}

variable "health_check_grace_seconds" {
  description = "ECS startup grace period per service. Auth retains the previous Terraform value until verified."
  type        = object({ atelier = number, auth = number })
  default     = { atelier = 300, auth = 120 }
  validation {
    condition     = alltrue([for seconds in values(var.health_check_grace_seconds) : seconds >= 0 && seconds <= 2147483647 && floor(seconds) == seconds])
    error_message = "Use an integer from 0 to 2147483647 seconds for each service."
  }
}

variable "auth_access_token_ttl" {
  description = "Optional Auth override. Leave null for the application's normal 15m; only set 2h to match an active benchmark revision or for a deliberate benchmark."
  type        = string
  default     = null
}

variable "desired_tasks_per_service" {
  description = "Task replicas per backend while benchmark_enabled is true. Zero stops compute but keeps the ALB."
  type        = number
  default     = 1
  validation {
    condition     = var.desired_tasks_per_service >= 0 && floor(var.desired_tasks_per_service) == var.desired_tasks_per_service
    error_message = "Use a nonnegative integer."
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
