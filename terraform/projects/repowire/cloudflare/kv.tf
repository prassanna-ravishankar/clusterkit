# OAUTH_KV for the native relay's OAuth provider (grants, tokens, client
# registrations). Terraform owns the namespaces; the relay's wrangler.jsonc
# binds them by id as OAUTH_KV. The worker writes the entries, never Terraform.
resource "cloudflare_workers_kv_namespace" "relay_native_shadow_oauth" {
  account_id = var.account_id
  title      = "repowire-relay-native-shadow-oauth"

  lifecycle {
    prevent_destroy = true
  }
}

resource "cloudflare_workers_kv_namespace" "relay_native_oauth" {
  account_id = var.account_id
  title      = "repowire-relay-native-oauth"

  lifecycle {
    prevent_destroy = true
  }
}

# Copy into repowire's relay wrangler.jsonc (kv_namespaces, binding OAUTH_KV).
output "oauth_kv" {
  description = "OAUTH_KV namespace ids, per environment"
  value = {
    shadow     = cloudflare_workers_kv_namespace.relay_native_shadow_oauth.id
    production = cloudflare_workers_kv_namespace.relay_native_oauth.id
  }
}
