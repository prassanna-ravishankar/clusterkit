# The existing proxied DNS records and Gateway stay available for recovery.
# Deploy the Workers fenced and verify the full private copy first. A route
# removal after opening writes also requires data reconciliation.
locals {
  registry_routes = {
    "a2aregistry.org/*"       = "a2a-registry-site"
    "www.a2aregistry.org/*"   = "a2a-registry-site"
    "hello.a2aregistry.org/*" = "a2a-registry-hello"
  }
}

resource "cloudflare_workers_route" "registry" {
  for_each = local.registry_routes
  zone_id  = cloudflare_workers_route.registry_admin.zone_id
  pattern  = each.key
  script   = each.value
}
