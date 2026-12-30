# Every Cloudflare API token, minted here and delivered to 1Password Hermes.
# Consumers read op://Hermes/<item_title>/password through the 1Password SDK.

# T2: runs terraform/projects/*/cloudflare. Cannot manage tokens (Cloudflare
# refuses that for API-created tokens), so minting stays with T1.
module "terraform_cf_resources" {
  source     = "../modules/account-token"
  account_id = var.account_id
  vault_id   = var.hermes_vault_id
  name       = "terraform-cf-resources"
  item_title = "cloudflare-tf terraform-cf-resources"

  policies = [
    {
      resources = local.account_resource
      permission_groups = [
        local.pg.account_settings_read,
        local.pg.workers_r2_storage_write,
        local.pg.d1_write,
        local.pg.workers_kv_storage_write,
        local.pg.queues_write,
        local.pg.access_apps_policies_write,
        local.pg.access_service_tokens_write,
        local.pg.notifications_write,
        local.pg.ai_gateway_write,    # torale: the dev AI Gateway and its spend limit
        local.pg.pages_read,          # feedforward: the imported spotify-redirect project (Write when it first changes)
        local.pg.email_sending_write, # torale: the mail.webwhen.ai sending subdomain (records stay in root DNS)
      ]
    },
    {
      # Zones whose Worker routes Terraform owns.
      resources = merge(
        local.zone_resource["repowire.io"],
        local.zone_resource["webwhen.ai"],
        local.zone_resource["a2aregistry.org"],
        local.zone_resource["bananagraph.com"],
        local.zone_resource["agentdance.ai"],
        local.zone_resource["agentstatuscodes.org"],
        local.zone_resource["commonobligations.org"],
        local.zone_resource["freetheclit.com"],
      )
      permission_groups = [
        local.pg.zone_read,
        local.pg.workers_routes_write,
      ]
    },
    {
      # Edge redirects: legacy torale.ai hosts and the www hosts.
      resources = merge(
        local.zone_resource["torale.ai"],
        local.zone_resource["webwhen.ai"],
        local.zone_resource["agentstatuscodes.org"],
        local.zone_resource["commonobligations.org"],
        local.zone_resource["freetheclit.com"],
      )
      permission_groups = [
        local.pg.zone_read,
        local.pg.dynamic_url_redirects_write,
      ]
    },
  ]
}

# webwhen dev and evals: calls the dev AI Gateway (authenticated) and reads its
# logs for per-request cost. Run and Read are account-scoped only, so this token
# can call every gateway in the account; only webwhen-dev exists, and it is BYOK.
module "webwhen_dev_ai_gateway" {
  source     = "../modules/account-token"
  account_id = var.account_id
  vault_id   = var.hermes_vault_id
  name       = "webwhen-dev-ai-gateway"
  item_title = "cloudflare-tf webwhen-dev-ai-gateway"

  policies = [
    {
      resources = local.account_resource
      permission_groups = [
        local.pg.ai_gateway_run,
        local.pg.ai_gateway_read,
      ]
    },
  ]
}

# webwhen prod Worker: calls the prod AI Gateway (authenticated). Run is
# account-scoped only, so it can call any gateway in the account (webwhen and
# webwhen-dev, both BYOK and spend-limited). Expires 30 days after the apply
# (grace 0): remove or re-scope before then.
module "webwhen_ai_gateway" {
  source        = "../modules/account-token"
  account_id    = var.account_id
  vault_id      = var.hermes_vault_id
  name          = "webwhen-ai-gateway"
  item_title    = "cloudflare-tf webwhen-ai-gateway"
  rotation_days = 30
  grace_days    = 0

  policies = [
    {
      resources         = local.account_resource
      permission_groups = [local.pg.ai_gateway_run]
    },
  ]
}

# A2A operator. D1 Read is account-wide, including databases outside A2A.
module "a2a_registry_d1_read" {
  source     = "../modules/account-token"
  account_id = var.account_id
  vault_id   = var.hermes_vault_id
  name       = "a2a-registry-d1-read"
  item_title = "cloudflare-tf a2a-registry-d1-read"

  policies = [{
    resources         = local.account_resource
    permission_groups = [local.pg.d1_read]
  }]
}

# Deploy tokens: replacements of the hand-minted tokens of 2026-12-11,
# narrowed to what wrangler needs now that Terraform owns routes, Access and
# buckets (no zone permissions beyond cache purge, no resource creation).

module "a2a_registry_deploy" {
  source     = "../modules/account-token"
  account_id = var.account_id
  vault_id   = var.hermes_vault_id
  name       = "a2a-registry-deploy"
  item_title = "cloudflare-tf a2a-registry-deploy"

  policies = [
    {
      # CI cache purge after site deploys. Routes are Terraform's.
      resources = local.zone_resource["a2aregistry.org"]
      permission_groups = [
        local.pg.cache_purge,
      ]
    },
    {
      resources = local.account_resource
      permission_groups = [
        local.pg.queues_write, # consumer registration on wrangler deploy
        local.pg.d1_write,     # wrangler d1 migrations and the ETL
        local.pg.workers_tail_read,
        local.pg.workers_scripts_write,
        local.pg.account_settings_read,
      ]
    },
  ]
}

# Native shadow Worker and D1 migrations. Containers Write is left over
# from the retired Go shadow and can be removed at credential rotation.
module "repowire_relay_shadow_deploy" {
  source     = "../modules/account-token"
  account_id = var.account_id
  vault_id   = var.hermes_vault_id
  name       = "repowire-relay-shadow-deploy"
  item_title = "cloudflare-tf repowire-relay-shadow-deploy"

  policies = [
    {
      resources = local.account_resource
      permission_groups = [
        local.pg.workers_containers_write,
        local.pg.workers_observability_read,
        local.pg.workers_tail_read,
        local.pg.workers_scripts_write,
        local.pg.account_settings_read,
        local.pg.d1_write, # native shadow: wrangler d1 migrations and the binding
        # No Workers R2 Storage Write: Terraform owns the buckets, and neither
        # shadow has an R2 binding (Litestream uses the bucket-scoped S3 token).
      ]
    },
  ]
}

# Legacy Go relay shadow, Litestream only: S3 credentials for one bucket (owned
# by terraform/projects/repowire/cloudflare). The native relay does not use it.
module "repowire_relay_shadow_r2" {
  source     = "../modules/account-token"
  account_id = var.account_id
  vault_id   = var.hermes_vault_id
  name       = "repowire-relay-shadow-r2"
  item_title = "cloudflare-tf repowire-relay-shadow-r2"
  r2_s3      = true

  policies = [
    {
      resources = { "com.cloudflare.edge.r2.bucket.${var.account_id}_default_repowire-relay-shadow" = "*" }
      permission_groups = [
        local.pg.r2_bucket_item_write,
        local.pg.r2_bucket_item_read,
      ]
    },
  ]
}

# Legacy Go relay production deploy (repowire-relay, retired 2026-12-29).
# Native production deploys use repowire_relay_native_deploy, but native
# tooling still reads this item: the leak drill queries Workers Logs with it
# (the native token has no Observability Read), and the native deploy script
# reads its account_id field. Move both before removing it.
module "repowire_relay_deploy" {
  source     = "../modules/account-token"
  account_id = var.account_id
  vault_id   = var.hermes_vault_id
  name       = "repowire-relay-deploy"
  item_title = "cloudflare-tf repowire-relay-deploy"

  policies = [
    {
      resources = local.account_resource
      permission_groups = [
        local.pg.workers_containers_write,
        local.pg.workers_observability_read,
        local.pg.workers_tail_read,
        local.pg.workers_scripts_write,
        local.pg.account_settings_read,
        local.pg.d1_write, # added for native before it had its own deploy token
        # No Workers R2 Storage Write, as for the shadow (no R2 binding).
      ]
    },
  ]
}

# Native relay production deploy (repowire relay-native, wrangler --env
# production): the Worker, its D1 migrations, and the OAUTH_KV binding. Also
# deploys the /d/ stub, repowire-relay-d-retired.
# Account-scoped (D1 and KV scope to the whole account only); no billing,
# member, token or registrar scopes. Expires 30 days after the apply
# (grace 0): the next credentials apply after that mints a replacement, so
# remove or re-scope it before then.
module "repowire_relay_native_deploy" {
  source        = "../modules/account-token"
  account_id    = var.account_id
  vault_id      = var.hermes_vault_id
  name          = "repowire-relay-native-deploy"
  item_title    = "cloudflare-tf repowire-relay-native-deploy"
  rotation_days = 30
  grace_days    = 0

  policies = [
    {
      resources = local.account_resource
      permission_groups = [
        local.pg.workers_scripts_write,
        local.pg.d1_write,
        local.pg.workers_kv_storage_read,
      ]
    },
  ]
}

# webwhen CI deploy (wrangler): Workers scripts with their DOs, Workflows, crons
# and rate limits; D1 migrations; the OpenNext cache populate writes to R2.
# Account-scoped, no zone permissions (routes and domains are Terraform-only).
# Expires 30 days after the apply (grace 0): remove or re-scope before then.
module "webwhen_deploy" {
  source        = "../modules/account-token"
  account_id    = var.account_id
  vault_id      = var.hermes_vault_id
  name          = "webwhen-deploy"
  item_title    = "cloudflare-tf webwhen-deploy"
  rotation_days = 30
  grace_days    = 0

  policies = [
    {
      resources = local.account_resource
      permission_groups = [
        local.pg.workers_scripts_write,
        local.pg.d1_write,
        local.pg.workers_r2_storage_write,
      ]
    },
  ]
}

# Legacy Go relay production, Litestream only: S3 credentials for the
# repowire-relay bucket. The native relay does not use it.
module "repowire_relay_r2" {
  source     = "../modules/account-token"
  account_id = var.account_id
  vault_id   = var.hermes_vault_id
  name       = "repowire-relay-r2"
  item_title = "cloudflare-tf repowire-relay-r2"
  r2_s3      = true

  policies = [
    {
      resources = { "com.cloudflare.edge.r2.bucket.${var.account_id}_default_repowire-relay" = "*" }
      permission_groups = [
        local.pg.r2_bucket_item_write,
        local.pg.r2_bucket_item_read,
      ]
    },
  ]
}

module "webwhen_shadow_deploy" {
  source     = "../modules/account-token"
  account_id = var.account_id
  vault_id   = var.hermes_vault_id
  name       = "webwhen-shadow-deploy"
  item_title = "cloudflare-tf webwhen-shadow-deploy"

  policies = [
    {
      resources = local.account_resource
      permission_groups = [
        local.pg.workers_containers_write,
        local.pg.workers_observability_read,
        local.pg.workers_tail_read,
        local.pg.workers_scripts_write,
        local.pg.account_settings_read,
      ]
    },
  ]
}

# Used by the Repowire static-sites GitHub environment (main and v* tags).
# Workers Scripts Write can change every Worker in the account, including
# the relay. Refresh the environment secret immediately on rotation.
module "repowire_sites_deploy" {
  source     = "../modules/account-token"
  account_id = var.account_id
  vault_id   = var.hermes_vault_id
  name       = "repowire-sites-deploy"
  item_title = "cloudflare-tf repowire-sites-deploy"

  policies = [{
    resources         = local.account_resource
    permission_groups = [local.pg.workers_scripts_write]
  }]
}

# Assets-only Workers of agent-status-codes, agentdance, clitcoin and
# common-obligations. Workers Scripts Write can change every Worker in the
# account. Routes and redirects are Terraform's.
module "static_sites_deploy" {
  source     = "../modules/account-token"
  account_id = var.account_id
  vault_id   = var.hermes_vault_id
  name       = "static-sites-deploy"
  item_title = "cloudflare-tf static-sites-deploy"

  policies = [{
    resources         = local.account_resource
    permission_groups = [local.pg.workers_scripts_write]
  }]
}

# bananagraph deploy (wrangler): the Worker and its D1 migrations. Both scopes
# cover the whole account. No R2 scope: binding a bucket needs only Workers
# Scripts Write, and Terraform owns the bucket. Routes are Terraform's too.
module "bananagraph_deploy" {
  source     = "../modules/account-token"
  account_id = var.account_id
  vault_id   = var.hermes_vault_id
  name       = "bananagraph-deploy"
  item_title = "cloudflare-tf bananagraph-deploy"

  policies = [{
    resources = local.account_resource
    permission_groups = [
      local.pg.workers_scripts_write,
      local.pg.d1_write,
    ]
  }]
}

# Account-wide invoice and usage reporting. Keep separate from deploy and CI tokens.
module "billing_read" {
  source     = "../modules/account-token"
  account_id = var.account_id
  vault_id   = var.hermes_vault_id
  name       = "billing-read"
  item_title = "cloudflare-tf billing-read"

  policies = [{
    resources         = local.account_resource
    permission_groups = [local.pg.billing_read]
  }]
}
