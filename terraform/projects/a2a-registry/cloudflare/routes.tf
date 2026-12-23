# The root handles proxied, originless records. Keep these Worker routes in place.
# Recovery requires restoring the runtime and reconciling writes before routing traffic.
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
