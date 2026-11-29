variable "services" {
  type = map(object({
    port = number
    prefix = string
    priority = number
    path = string
  }))
}

variable "benchmark_enabled" {
  type = bool
}

variable "applications" {
  type = map(object({
    image_tag = string
    db_host = string
    db_name = string
  }))
}

variable "task_cpu" {
  type = number
}

variable "task_memory" {
  type = number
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
