variable "services" {
  type = map(object({
    port     = number
    prefix   = string
    priority = number
    path     = string
  }))
}

variable "benchmark_enabled" {
  type = bool
}

variable "health_paths" {
  type = object({
    atelier = string
    auth    = string
  })
}

variable "target_group_health" {
  type = map(object({
    matcher             = string
    interval            = number
    timeout             = number
    healthy_threshold   = number
    unhealthy_threshold = number
  }))
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "alb_security_group_id" {
  type = string
}
