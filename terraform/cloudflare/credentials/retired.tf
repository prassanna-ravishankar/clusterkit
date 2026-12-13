# Hand-minted tokens of 2026-12-11 (all four by the orchestrator, with the
# full-access token), replaced by the modules in tokens.tf.
# Step 1 (this file): import them with config matching the live tokens, so the
# plan is import-only. Step 2, after every lane confirms it reads the new
# Hermes item: delete this file; that apply revokes all four. The old Hermes
# items (API Credential category) are archived by the orchestrator.
#
# Same canonical policy order as modules/account-token (see there).

locals {
  r2_relay_shadow = { "com.cloudflare.edge.r2.bucket.${var.account_id}_default_repowire-relay-shadow" = "*" }

  retired = {
    a2a_registry = {
      id         = "3244d9d59a210d347a44ff6bb8d08348"
      name       = "a2a-registry-cloudflare"
      expires_on = "2027-03-11T03:39:07Z"
      policies = [
        {
          resources         = local.zone_resource["a2aregistry.org"]
          permission_groups = [local.pg.zone_read, local.pg.workers_routes_write, local.pg.cache_purge]
        },
        {
          resources = local.account_resource
          permission_groups = [
            local.pg.queues_write, local.pg.d1_write, local.pg.workers_tail_read,
            local.pg.access_service_tokens_write, local.pg.workers_scripts_write,
            local.pg.account_settings_read, local.pg.access_apps_policies_write,
          ]
        },
      ]
    }
    relay_shadow = {
      id         = "7d469ba637305f5e16ed7114ede3295d"
      name       = "repowire-relay-shadow"
      expires_on = "2027-03-11T04:18:58Z"
      policies = [
        {
          resources = local.account_resource
          permission_groups = [
            local.pg.workers_containers_write, local.pg.workers_observability_read,
            local.pg.workers_r2_storage_write, local.pg.workers_tail_read,
            local.pg.workers_scripts_write, local.pg.account_settings_read,
          ]
        },
      ]
    }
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
    webwhen_shadow = {
      id         = "a4de7c8518c3493e883cb88a260c0e8f"
      name       = "webwhen-shadow"
      expires_on = "2027-03-11T04:19:30Z"
      policies = [
        {
          resources = local.account_resource
          permission_groups = [
            local.pg.workers_containers_write, local.pg.workers_observability_read,
            local.pg.workers_tail_read, local.pg.workers_scripts_write,
            local.pg.account_settings_read,
          ]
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
