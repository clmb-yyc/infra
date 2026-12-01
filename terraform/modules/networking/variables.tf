variable "services" {
  type = map(object({
    port     = number
    prefix   = string
    priority = number
    path     = string
  }))
}

variable "vpc_cidr" {
  type = string
}

variable "public_subnets" {
  type = map(object({
    cidr                       = string
    az                         = string
    name                       = string
    map_public_ip_on_launch    = bool
    explicit_route_association = bool
  }))
}

variable "tester_ipv4_cidr" {
  type = string
}

variable "security_group_descriptions" {
  type = object({
    alb     = string
    atelier = string
    auth    = string
  })
}
