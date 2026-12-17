# webwhen on Cloudflare (Phase 0). Terraform owns the databases; the torale
# repo owns their tables as wrangler D1 migrations (cloudflare/webwhen/migrations).
resource "cloudflare_d1_database" "webwhen" {
  account_id            = var.account_id
  name                  = "webwhen"
  primary_location_hint = "enam"
  # Explicit default: left unset, provider v5 proposes a no-op update every plan.
  read_replication = { mode = "disabled" }

  lifecycle {
    prevent_destroy = true
  }
}

resource "cloudflare_d1_database" "webwhen_staging" {
  account_id            = var.account_id
  name                  = "webwhen-staging"
  primary_location_hint = "enam"
  read_replication      = { mode = "disabled" }

  lifecycle {
    prevent_destroy = true
  }
}

# Copy into torale's cloudflare/webwhen/wrangler.jsonc (d1_databases, binding DB).
output "wrangler" {
  description = "Values to pin in wrangler.jsonc"
  value = {
    d1_database_name         = cloudflare_d1_database.webwhen.name
    d1_database_id           = cloudflare_d1_database.webwhen.uuid
    d1_staging_database_name = cloudflare_d1_database.webwhen_staging.name
    d1_staging_database_id   = cloudflare_d1_database.webwhen_staging.uuid
    next_cache_bucket        = cloudflare_r2_bucket.webwhen_next_cache.name
    next_cache_bucket_stage  = cloudflare_r2_bucket.webwhen_staging_next_cache.name
  }
}
