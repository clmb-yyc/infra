variable "services" {
  type = map(object({
    port     = number
    prefix   = string
    priority = number
    path     = string
  }))
}

variable "applications" {
  type = map(object({
    image_ref                = string
    db_url                   = string
    metrics_logging_enabled  = optional(bool)
    hikari_maximum_pool_size = optional(number)
    tomcat_max_threads       = optional(number)
  }))
}

variable "task_sizes" {
  type = map(object({ cpu = number, memory = number }))
}

variable "service_names" {
  type = map(string)
}

variable "health_check_grace_seconds" {
  type = map(number)
}

variable "auth_access_token_ttl" {
  type = string
}

variable "desired_tasks_per_service" {
  type = number
}

variable "aws_region" {
  type = string
}

variable "execution_role_arns" {
  type = map(string)
}

variable "repository_urls" {
  type = map(string)
}

variable "secret_arns" {
  type = map(string)
}

variable "log_group_names" {
  type = map(string)
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "app_security_group_ids" {
  type = map(string)
}

variable "target_group_arns" {
  type = map(string)
}
