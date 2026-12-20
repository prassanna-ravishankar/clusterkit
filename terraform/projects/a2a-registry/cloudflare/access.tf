# Protect every path on a separate admin origin. The public API also uses
# /api/agents/:id for anonymous GETs, so do not gate that path on the apex.
# This application creates no DNS records or Worker routes.
variable "admin_email" {
  description = "Single human allowed into registry administration. Set via TF_VAR_admin_email."
  type        = string
  sensitive   = true
  nullable    = false
  validation {
    condition     = can(regex("^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+[.][A-Za-z]{2,}$", var.admin_email))
    error_message = "Supply exactly one administrator email address."
  }
}

resource "cloudflare_zero_trust_access_application" "registry_admin" {
  account_id                 = var.account_id
  name                       = "A2A Registry administration"
  type                       = "self_hosted"
  domain                     = "admin.a2aregistry.org"
  app_launcher_visible       = false
  session_duration           = "4h"
  http_only_cookie_attribute = true

  policies = [{
    name       = "Registry owner"
    decision   = "allow"
    precedence = 1
    include    = [{ email = { email = var.admin_email } }]
  }]
}

output "admin_audience" {
  description = "Set ACCESS_AUD on the protected administration Worker."
  value       = cloudflare_zero_trust_access_application.registry_admin.aud
}

resource "cloudflare_workers_route" "registry_admin" {
  zone_id = "9dbe037cf8e69ded608e718dd47c4d95"
  pattern = "admin.a2aregistry.org/*"
  script  = "a2a-registry-admin"
}
