# All three hosts go to one Worker. Apply only after the Worker is deployed and
# checked. The proxied A records stay on the Gateway IP (root dns.tf owns the
# apex, ExternalDNS owns www and api), so removing the routes rolls back to GKE.
locals {
  worker_hosts = toset(["bananagraph.com", "www.bananagraph.com", "api.bananagraph.com"])
}

variable "bananagraph_zone_id" {
  description = "bananagraph.com zone"
  type        = string
  default     = "af3f2b2569cbaa24a2a2175d84b5a016"
}

resource "cloudflare_workers_route" "bananagraph" {
  for_each = local.worker_hosts

  zone_id = var.bananagraph_zone_id
  pattern = "${each.key}/*"
  script  = "bananagraph"
}
