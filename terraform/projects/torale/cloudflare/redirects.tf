# Permanent redirects at the edge, keeping path and query. They run before the
# proxied DNS records reach an origin, so the GKE HTTPRoutes that served them
# (torale repo, helm/torale) can go.
# Each ruleset is its zone's whole http_request_dynamic_redirect phase: put any
# other single redirect for the zone here too.
variable "torale_zone_id" {
  description = "torale.ai zone"
  type        = string
  default     = "643857070153106adc3aa071170d54fe"
}

locals {
  edge_redirects = {
    torale = {
      zone_id = var.torale_zone_id
      hosts = {
        "torale.ai"      = "webwhen.ai"
        "api.torale.ai"  = "api.webwhen.ai"
        "docs.torale.ai" = "docs.webwhen.ai"
      }
    }
    webwhen = {
      zone_id = var.webwhen_zone_id
      hosts = {
        "www.webwhen.ai" = "webwhen.ai"
      }
    }
  }
}

resource "cloudflare_ruleset" "edge_redirects" {
  for_each = local.edge_redirects

  zone_id = each.value.zone_id
  name    = "Host redirects"
  kind    = "zone"
  phase   = "http_request_dynamic_redirect"

  rules = [
    for from, to in each.value.hosts : {
      ref         = replace(from, ".", "_")
      description = "${from} to ${to}"
      expression  = "(http.host eq \"${from}\")"
      action      = "redirect"
      action_parameters = {
        from_value = {
          status_code           = 301
          preserve_query_string = true
          target_url = {
            expression = "concat(\"https://${to}\", http.request.uri.path)"
          }
        }
      }
    }
  ]
}
