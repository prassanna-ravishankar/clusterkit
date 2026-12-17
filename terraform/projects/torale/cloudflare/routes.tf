# Worker routes on webwhen.ai, from the "Cutover route map" in the torale
# Cloudflare-native plan (vault projects/torale/torale-cloudflare-native-plan.md).
# Staging only: these restore staging.webwhen.ai and api-staging.webwhen.ai,
# which GKE staging served (0 replicas, 503) until these routes. Prod patterns
# are added at cutover, with Prass's OK.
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
