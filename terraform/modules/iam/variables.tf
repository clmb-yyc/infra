variable "services" {
  type = map(object({
    port = number
    prefix = string
    priority = number
    path = string
  }))
}

variable "github_oidc_subjects" {
  type = object({
    atelier = string
    auth = string
  })
}

variable "secret_arns" {
  type = map(string)
}

variable "repository_arns" {
  type = map(string)
}
