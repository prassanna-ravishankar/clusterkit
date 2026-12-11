# Litestream replica of the relay's SQLite (shadow). Created by the relay lane
# with wrangler on 2026-12-11; imported, so nothing is recreated.
resource "cloudflare_r2_bucket" "relay_shadow" {
  account_id    = var.account_id
  name          = "repowire-relay-shadow"
  location      = "WEUR"
  jurisdiction  = "default"
  storage_class = "Standard"

  lifecycle {
    prevent_destroy = true
  }
}

import {
  to = cloudflare_r2_bucket.relay_shadow
  id = "${var.account_id}/repowire-relay-shadow/default"
}

output "relay_shadow_bucket" {
  value = cloudflare_r2_bucket.relay_shadow.name
}

# Production Litestream replica. Empty until T0 seeds it (relay cutover
# runbook, prerequisite 3). Same location as the shadow it was tested against.
resource "cloudflare_r2_bucket" "relay" {
  account_id    = var.account_id
  name          = "repowire-relay"
  location      = "WEUR"
  jurisdiction  = "default"
  storage_class = "Standard"

  lifecycle {
    prevent_destroy = true
  }
}

output "relay_bucket" {
  value = cloudflare_r2_bucket.relay.name
}
