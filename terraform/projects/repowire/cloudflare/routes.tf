# T0 of the relay cutover: relay.repowire.io/* is served by the Worker
# repowire-relay (deployed by wrangler from the repowire repo, no routes in its
# wrangler config). Merge and apply only at T0 with Prass's OK.
# Rollback: revert this file and apply; traffic falls back to the GKE origin
# while relay.repowire.io still points at the Gateway (see dns.tf in root).
# Needs the proxied relay.repowire.io record, owned by root Terraform after the
# ExternalDNS handover (clusterkit #16).

variable "repowire_zone_id" {
  description = "repowire.io zone"
  type        = string
  default     = "6e404d07f03aa873cbdeb88ad125ae51"
}

resource "cloudflare_workers_route" "relay" {
  zone_id = var.repowire_zone_id
  pattern = "relay.repowire.io/*"
  script  = "repowire-relay"
}
