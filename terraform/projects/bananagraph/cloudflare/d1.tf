# Terraform owns the database; the bananagraph repo owns its tables as wrangler
# D1 migrations. It starts empty: no data is copied from Cloud SQL.
resource "cloudflare_d1_database" "bananagraph" {
  account_id            = var.account_id
  name                  = "bananagraph"
  primary_location_hint = "enam"
  # Explicit default: left unset, provider v5 proposes a no-op update every plan.
  read_replication = { mode = "disabled" }

  lifecycle {
    prevent_destroy = true
  }
}

# Copy into bananagraph's wrangler.jsonc (d1_databases and r2_buckets bindings).
output "wrangler" {
  description = "Values to pin in wrangler.jsonc"
  value = {
    d1_database_name = cloudflare_d1_database.bananagraph.name
    d1_database_id   = cloudflare_d1_database.bananagraph.uuid
    assets_bucket    = cloudflare_r2_bucket.assets.name
  }
}
