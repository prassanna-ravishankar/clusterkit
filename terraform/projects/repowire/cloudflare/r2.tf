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
