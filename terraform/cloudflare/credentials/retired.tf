# Hand-minted tokens of 2026-12-11 (all four by the orchestrator, with the
# full-access token), replaced by the modules in tokens.tf.
# Step 1: imported with config matching the live tokens (import-only plan).
# Step 2a (2026-12-13): a2a-registry-cloudflare, repowire-relay-shadow and
# webwhen-shadow revoked by removing them here; their lanes confirmed exact
# refs to the new Hermes items. Step 2b: delete this file to revoke
# repowire-relay-shadow-r2 once the relay shadow redeploys onto the new R2
# key (its running container still replicates with this one). The old Hermes
# items are deleted by the orchestrator after revocation.
#
# Same canonical policy order as modules/account-token (see there).

locals {
  r2_relay_shadow = { "com.cloudflare.edge.r2.bucket.${var.account_id}_default_repowire-relay-shadow" = "*" }

  retired = {
    relay_shadow_r2 = {
      id         = "b1bd56df419a512238f9fbfd7629bfdc"
      name       = "repowire-relay-shadow-r2"
      expires_on = "2027-03-11T05:15:21Z"
      policies = [
        {
          resources         = local.r2_relay_shadow
          permission_groups = [local.pg.r2_bucket_item_write, local.pg.r2_bucket_item_read]
        },
      ]
    }
  }
}

import {
  for_each = local.retired
  to       = cloudflare_account_token.retired[each.key]
  id       = "${var.account_id}/${each.value.id}"
}

resource "cloudflare_account_token" "retired" {
  for_each = local.retired

  account_id = var.account_id
  name       = each.value.name
  expires_on = each.value.expires_on
  policies = [
    for p in sort([for p in each.value.policies : jsonencode(p.resources)]) : {
      effect            = "allow"
      resources         = p
      permission_groups = [for id in sort(one([for q in each.value.policies : q.permission_groups if jsonencode(q.resources) == p])) : { id = id }]
    }
  ]
}
