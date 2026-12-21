# Worker routes on webwhen.ai, from the "Cutover route map" in the torale
# Cloudflare-native plan (vault projects/torale/torale-cloudflare-native-plan.md).
# Apply the fence first. Switch to the application only after import and verification.
# The most specific pattern wins, so the path routes beat the host catchall.
# Path patterns end in * so URLs with a query string still match.
# The DNS records are proxied A records written by ExternalDNS (upsert-only),
# so they stay when the GKE HTTPRoutes go.
# Workers are deployed by wrangler (torale repo), with no routes in its config.

locals {
  webwhen_staging_routes = {
    "api-staging.webwhen.ai/*"                  = "webwhen-staging"
    "staging.webwhen.ai/robots.txt*"            = "webwhen-staging"
    "staging.webwhen.ai/changelog.xml*"         = "webwhen-staging"
    "staging.webwhen.ai/static/changelog.json*" = "webwhen-staging"
    "staging.webwhen.ai/*"                      = "webwhen-web-staging"
  }
}

resource "cloudflare_workers_route" "webwhen_staging" {
  for_each = local.webwhen_staging_routes

  zone_id = var.webwhen_zone_id
  pattern = each.key
  script  = each.value
}

locals {
  webwhen_production_routes = {
    "api.webwhen.ai/*"                  = "webwhen"
    "webwhen.ai/robots.txt*"            = "webwhen"
    "webwhen.ai/changelog.xml*"         = "webwhen"
    "webwhen.ai/static/changelog.json*" = "webwhen"
    "webwhen.ai/*"                      = "webwhen-web"
  }
}

locals {
  # Set true on all five routes before any rollback or frozen transfer.
  webwhen_maintenance = false
}

resource "cloudflare_workers_route" "webwhen_production" {
  for_each = local.webwhen_production_routes

  zone_id = var.webwhen_zone_id
  pattern = each.key
  script  = local.webwhen_maintenance ? "webwhen-fence" : each.value
}

# Separate from the application fence. Docs are static and use no app data.
# Keep the existing proxied DNS record and Gateway fallback during recovery.
resource "cloudflare_workers_route" "webwhen_docs" {
  zone_id = var.webwhen_zone_id
  pattern = "docs.webwhen.ai/*"
  script  = "webwhen-docs"
}
