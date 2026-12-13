# Native relay (stage 2) shadow database, bound by the workers.dev shadow.
# Terraform owns the database; the repowire repo owns its tables as wrangler
# D1 migrations (`wrangler d1 migrations apply --remote`). The production
# database (repowire-relay-native) waits for the native cutover runbook.
resource "cloudflare_d1_database" "relay_native_shadow" {
  account_id            = var.account_id
  name                  = "repowire-relay-native-shadow"
  primary_location_hint = "weur" # beside the WEUR R2 buckets
  # Read replicas for the dial path's key read (withSession "first-unconstrained").
  # Shadow only, as a latency measurement; prod stays on the primary until decided.
  read_replication = { mode = "auto" }

  lifecycle {
    prevent_destroy = true
  }
}

# Copy into repowire's relay wrangler.jsonc (d1_databases binding).
output "wrangler" {
  description = "Values to pin in wrangler.jsonc"
  value = {
    d1_shadow_database_name = cloudflare_d1_database.relay_native_shadow.name
    d1_shadow_database_id   = cloudflare_d1_database.relay_native_shadow.uuid
  }
}
