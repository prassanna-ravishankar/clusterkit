# Dev and eval traffic for the Cloudflare rewrite. It uses the prod Gemini key
# (Prass, 2026-12-15), so this gateway's spend limit is the only cap on it.
# Prod traffic never passes here: GKE calls Google directly, and the Workers
# prod gateway comes with Phase 7. Spend here is therefore dev spend; requests
# also carry cf-aig-metadata {"env":"dev", ...} for per-lane breakdowns.
resource "cloudflare_ai_gateway" "webwhen_dev" {
  account_id = var.account_id
  id         = "webwhen-dev"

  authentication = true # callers need an AI Gateway Run token
  byok_only      = true # our own provider key only; no Unified Billing fallback

  cache_ttl                  = 0 # evals re-run the same prompts; every run must reach the model
  cache_invalidate_on_update = true
  collect_logs               = true # per-request cost and tokens for the eval report
  log_management             = 100000
  log_management_strategy    = "DELETE_OLDEST"

  rate_limiting_interval = 0
  rate_limiting_limit    = 0

  spend_limits = {
    enabled = true
    rules = [
      {
        limit_type = "cost" # USD, as the gateway prices the request
        limit      = 10     # Prass, 2026-12-17 (was 5)
        # One week, assuming seconds. The unit is undocumented (provider, SDKs and
        # API reference say only "integer >= 0"). Read it back from the API after apply.
        window    = 604800
        technique = "fixed"
        enabled   = true
      },
    ]
  }

  lifecycle {
    prevent_destroy = true
  }
}

# Production gateway for the Workers rewrite (Phase 7 traffic). Authenticated,
# so nothing can call it until an AI Gateway Run token exists. Spend limit set
# by Prass (2026-12-17): $20 a week.
resource "cloudflare_ai_gateway" "webwhen" {
  account_id = var.account_id
  id         = "webwhen"

  authentication = true
  byok_only      = true

  cache_ttl                  = 0
  cache_invalidate_on_update = true
  collect_logs               = true # the Worker sends cf-aig-collect-log-payload: false
  log_management             = 100000
  log_management_strategy    = "DELETE_OLDEST"

  rate_limiting_interval = 0
  rate_limiting_limit    = 0

  spend_limits = {
    enabled = true
    rules = [
      {
        limit_type = "cost"
        limit      = 20
        window     = 604800 # one week, as on webwhen-dev (read back after #31's apply)
        technique  = "fixed"
        enabled    = true
      },
    ]
  }

  lifecycle {
    prevent_destroy = true
  }
}

output "ai_gateway" {
  description = "Gateway id for the webwhen worker and eval harness"
  value = {
    dev_gateway_id  = cloudflare_ai_gateway.webwhen_dev.id
    prod_gateway_id = cloudflare_ai_gateway.webwhen.id
  }
}
