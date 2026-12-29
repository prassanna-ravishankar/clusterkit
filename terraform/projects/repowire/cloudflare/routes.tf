# relay.repowire.io/* is served by the native relay Worker repowire-relay-native
# (repowire relay-native/wrangler.jsonc, env production, deployed by wrangler
# with no routes in its config) since the native switch on 2026-12-17 (#38).
# The Go relay Worker it replaced (repowire-relay, #17) was left deployed but
# held, answering 503. It is historical: its data stops at the switch, so do
# not point this route back at it.
# Needs the proxied relay.repowire.io record, owned by root Terraform (dns.tf).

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
