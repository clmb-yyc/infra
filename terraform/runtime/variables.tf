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
  description = "Per-service HTTP health check settings."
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

variable "foundation" {
  description = "Resource identifiers exported by the foundation root."
  type = object({
    vpc_id                 = string
    public_subnet_ids      = list(string)
    alb_security_group_id  = string
    app_security_group_ids = map(string)
    execution_role_arns    = map(string)
    repository_urls        = map(string)
    secret_arns            = map(string)
    log_group_names        = map(string)
  })
}

variable "applications" {
  description = "Image and credential-free JDBC URL for each service. Optional settings support benchmarking."
  type = map(object({
    image_ref                = string
    db_url                   = string
    metrics_logging_enabled  = optional(bool)
    hikari_maximum_pool_size = optional(number)
    tomcat_max_threads       = optional(number)
  }))
  validation {
    condition = toset(keys(var.applications)) == toset(["atelier", "auth"]) && alltrue([
      for a in values(var.applications) :
      a.image_ref != "latest" &&
      can(regex("^(sha256:[a-f0-9]{64}|[A-Za-z0-9_][A-Za-z0-9_.-]{0,127})$", a.image_ref)) &&
      can(regex("^jdbc:postgresql://[A-Za-z0-9.-]+(:[0-9]+)?/[A-Za-z0-9_-]+(\\?[^#]+)?$", a.db_url)) &&
      !can(regex("(?i)[?&](user(name)?|[^=&#]*(password|secret|token)[^=&#]*)=", a.db_url))
    ])
    error_message = "Provide both services with an immutable ECR tag or sha256 digest and a PostgreSQL JDBC URL without credentials."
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
  description = "ECS service names."
  type        = object({ atelier = string, auth = string })
  default = {
    atelier = "clmb-atelier-service"
    auth    = "clmb-auth-service"
  }
}

variable "health_check_grace_seconds" {
  description = "ECS startup grace period per service as captured in Calgary."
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
  description = "Task replicas per backend. Zero stops compute while keeping the ALB."
  type        = number
  default     = 1
  validation {
    condition     = var.desired_tasks_per_service >= 0 && floor(var.desired_tasks_per_service) == var.desired_tasks_per_service
    error_message = "Use a nonnegative integer."
  }
}
