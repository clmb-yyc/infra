variable "services" {
  type = map(object({
    port = number
    prefix = string
    priority = number
    path = string
  }))
}

variable "log_retention_days" {
  type = number
}
