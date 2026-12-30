# All three hosts go to one Worker. Apply only after the Worker is deployed and
# checked. DNS records are local.edge_hosts in root dns.tf: they have no origin,
# so a host with no route returns a Cloudflare error.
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
