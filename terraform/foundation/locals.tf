locals {
  services = {
    atelier = { port = 8080, prefix = "ATELIER", priority = 2, path = "/api/*" }
    auth    = { port = 8081, prefix = "AUTH", priority = 1, path = "/api/auth/*" }
  }

}
