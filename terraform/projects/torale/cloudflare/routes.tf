# Worker routes on webwhen.ai, from the "Cutover route map" in the torale
# Cloudflare-native plan (vault projects/torale/torale-cloudflare-native-plan.md).
# Apply production routes only after the frozen import and rollback gates pass.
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

variable "webwhen_maintenance" {
  description = "Temporarily serve maintenance responses on both production hosts during a fenced transfer."
  type        = bool
  default     = false
}

resource "cloudflare_workers_route" "webwhen_production" {
  for_each = local.webwhen_production_routes

  zone_id = var.webwhen_zone_id
  pattern = each.key
  script  = var.webwhen_maintenance ? "webwhen-fence" : each.value
}
