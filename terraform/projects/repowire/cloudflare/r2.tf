# Litestream replica of the legacy Go relay's SQLite (shadow). Created by the
# relay lane with wrangler on 2026-12-11; imported, so nothing is recreated.
# The native relay has no R2 binding.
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

# Litestream replica of the legacy Go relay's production SQLite. Historical
# backup: its data stops at the native switch (2026-12-17), and the native
# relay keeps its state in D1, KV and Durable Objects instead.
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
