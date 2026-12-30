# One entry per zone. Add a host to routes only after its Worker is deployed
# and checked. DNS records are local.edge_hosts in root dns.tf: they have no
# origin, so a host with no route or redirect returns a Cloudflare error.
locals {
  sites = {
    "agentdance.ai" = {
      zone_id   = "ce8389e46dfead41db9b3827698d1169"
      routes    = { "agentdance.ai" = "agentdance-landing" }
      redirects = {}
    }
    "agentstatuscodes.org" = {
      zone_id   = "98ea7711f2eb89150f5ca8eb4d9d98cc"
      routes    = { "agentstatuscodes.org" = "agent-status-codes" }
      redirects = { "www.agentstatuscodes.org" = "agentstatuscodes.org" }
    }
    "commonobligations.org" = {
      zone_id   = "8f92c9ba946d8c0752c65de5e61311b9"
      routes    = { "commonobligations.org" = "common-obligations" }
      redirects = { "www.commonobligations.org" = "commonobligations.org" }
    }
    "freetheclit.com" = {
      zone_id = "4a47d7b69a61a9c99c52affc25233516"
      routes = {
        "freetheclit.com"          = "clitcoin-web"
        "metadata.freetheclit.com" = "clitcoin-metadata"
      }
      redirects = { "www.freetheclit.com" = "freetheclit.com" }
    }
  }

  routes = merge([
    for site in local.sites : {
      for host, script in site.routes : host => { zone_id = site.zone_id, script = script }
    }
  ]...)
}

resource "cloudflare_workers_route" "site" {
  for_each = local.routes

  zone_id = each.value.zone_id
  pattern = "${each.key}/*"
  script  = each.value.script
}

# Permanent host redirects, keeping path and query. Each ruleset is its zone's
# whole http_request_dynamic_redirect phase: put any other single redirect for
# the zone here too.
resource "cloudflare_ruleset" "redirects" {
  for_each = { for name, site in local.sites : name => site if length(site.redirects) > 0 }

  zone_id = each.value.zone_id
  name    = "Host redirects"
  kind    = "zone"
  phase   = "http_request_dynamic_redirect"

  rules = [
    for from, to in each.value.redirects : {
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
