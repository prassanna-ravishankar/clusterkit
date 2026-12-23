# Native switch: relay.repowire.io/* moves from the Go relay Worker
# (repowire-relay, stage-1 T0, #17) to the native relay Worker
# repowire-relay-native (repowire relay-native/wrangler.jsonc, env production,
# deployed by wrangler with no routes in its config). Merge and apply only at
# the native T0, after the native Worker is deployed and verified.
# The script change is an in-place update of the route (only zone_id forces
# replacement), so there is no moment without a route.
# Rollback: set script back to "repowire-relay" and apply.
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
  script  = "repowire-relay-native"
}

# Assets-only Workers published by Repowire. The apex and docs have no
# wildcard subdomains so the relay stays on its own Worker.
resource "cloudflare_workers_route" "web" {
  zone_id = var.repowire_zone_id
  pattern = "repowire.io/*"
  script  = "repowire-web"
}

resource "cloudflare_workers_route" "docs" {
  zone_id = var.repowire_zone_id
  pattern = "docs.repowire.io/*"
  script  = "repowire-docs"
}
