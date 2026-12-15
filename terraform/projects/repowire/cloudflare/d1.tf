# Native relay (stage 2) shadow database, bound by the workers.dev shadow.
# Terraform owns the database; the repowire repo owns its tables as wrangler
# D1 migrations (`wrangler d1 migrations apply --remote`).
resource "cloudflare_d1_database" "relay_native_shadow" {
  account_id            = var.account_id
  name                  = "repowire-relay-native-shadow"
  primary_location_hint = "weur" # beside the WEUR R2 buckets
  # Explicit default: left unset, provider v5 proposes a no-op update every plan.
  read_replication = { mode = "disabled" }

  lifecycle {
    prevent_destroy = true
  }
}

# Native relay production database, bound by the production native Worker.
resource "cloudflare_d1_database" "relay_native" {
  account_id            = var.account_id
  name                  = "repowire-relay-native"
  primary_location_hint = "weur"
  read_replication      = { mode = "disabled" }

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
    d1_database_name        = cloudflare_d1_database.relay_native.name
    d1_database_id          = cloudflare_d1_database.relay_native.uuid
  }
}
