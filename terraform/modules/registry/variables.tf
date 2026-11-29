variable "services" {
  type = map(object({
    port = number
    prefix = string
    priority = number
    path = string
  }))
}
