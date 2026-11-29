variable "secret_names" {
  type = object({
    atelier = string
    auth = string
    jwt = string
  })
}
