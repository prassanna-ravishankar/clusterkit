# Retired legacy path: relay.repowire.io/d/* goes to the no-logs 410 stub
# Worker repowire-relay-d-retired (repowire #1419, deployed by wrangler, no
# routes in its config). More specific than the relay route, so /d/ never
# reaches a relay Worker. Live since the native switch (2026-12-17, #36) and
# independent of the legacy Go relay: keep the route and the stub when that
# relay is deleted.

resource "cloudflare_workers_route" "relay_d_retired" {
  zone_id = var.repowire_zone_id
  pattern = "relay.repowire.io/d/*"
  script  = "repowire-relay-d-retired"
}
