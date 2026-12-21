resource "cloudflare_zero_trust_access_service_token" "registry_operator" {
  account_id = var.account_id
  name       = "A2A Registry operator"
  duration   = "8760h"
}

# The more specific application replaces the human admin policy on /ops/*.
# Service Auth is called non_identity by the API. Only this token qualifies.
resource "cloudflare_zero_trust_access_application" "registry_operator" {
  account_id                = var.account_id
  name                      = "A2A Registry operator"
  type                      = "self_hosted"
  domain                    = "admin.a2aregistry.org/ops/*"
  app_launcher_visible      = false
  service_auth_401_redirect = true

  policies = [{
    name       = "Registry operator service token only"
    decision   = "non_identity"
    precedence = 1
    include = [{
      service_token = { token_id = cloudflare_zero_trust_access_service_token.registry_operator.id }
    }]
  }]

  lifecycle {
    postcondition {
      condition     = self.aud != null && self.aud != "" && self.aud != cloudflare_zero_trust_access_application.registry_admin.aud
      error_message = "The operator requires a dedicated audience distinct from the human admin application."
    }
  }
}

output "operator_audience" {
  description = "Validate only this Access audience on /ops/* and reject it on human admin endpoints."
  value       = cloudflare_zero_trust_access_application.registry_operator.aud
}

# Transfer directly to the operator's secret store. JSON output reveals both fields.
output "operator_credentials" {
  description = "Cloudflare Access service token for the A2A operator."
  sensitive   = true
  value = {
    client_id     = cloudflare_zero_trust_access_service_token.registry_operator.client_id
    client_secret = cloudflare_zero_trust_access_service_token.registry_operator.client_secret
  }
}

# A more specific path than the owner-only triage reader. Access must also
# issue a distinct service assertion before this Worker accepts any request.
resource "cloudflare_workers_route" "registry_operator" {
  zone_id = cloudflare_workers_route.registry_admin.zone_id
  pattern = "admin.a2aregistry.org/ops/*"
  script  = "a2a-registry-operator"
}
