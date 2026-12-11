# One account-owned Cloudflare API token, rotated on a schedule, delivered to
# 1Password. The token value reaches 1Password through a write-only argument,
# so the only copy in state is cloudflare_account_token.value (CSEK-encrypted
# bucket, see scripts/bootstrap_cf_state.py).
#
# Rotation: time_rotating expires every rotation_days. The next apply after
# that replaces the token (create_before_destroy, so a new one exists before
# the old is revoked) and bumps the 1Password item. The token itself expires
# grace_days after the rotation date, in case nobody applies on time.
#
# r2_s3 = true stores S3-style credentials instead (R2 API tokens): access key
# id = token id, secret access key = sha256(token value).

terraform {
  required_providers {
    cloudflare = {
      source = "cloudflare/cloudflare"
    }
    onepassword = {
      source = "1Password/onepassword"
    }
    time = {
      source = "hashicorp/time"
    }
  }
}

locals {
  policies_by_resources = {
    for p in var.policies : jsonencode(p.resources) => {
      effect            = "allow"
      permission_groups = [for id in sort(p.permission_groups) : { id = id }]
      resources         = jsonencode(p.resources)
    }
  }
}

resource "time_rotating" "this" {
  rotation_days = var.rotation_days
}

resource "cloudflare_account_token" "this" {
  account_id = var.account_id
  name       = var.name
  expires_on = formatdate("YYYY-MM-DD'T'hh:mm:ss'Z'", timeadd(time_rotating.this.rotation_rfc3339, "${var.grace_days * 24}h"))

  # Canonical order (policies by resources JSON, groups by id): the provider
  # reads tokens back in this order, so any other order is a permanent diff.
  policies = [
    for k in sort(keys(local.policies_by_resources)) : local.policies_by_resources[k]
  ]

  lifecycle {
    create_before_destroy = true
    replace_triggered_by  = [time_rotating.this]
  }
}

resource "onepassword_item" "this" {
  vault    = var.vault_id
  title    = var.item_title
  category = var.r2_s3 ? "login" : "password"
  tags     = ["cloudflare", "terraform", "clusterkit"]

  username            = var.r2_s3 ? cloudflare_account_token.this.id : null
  password_wo         = var.r2_s3 ? sha256(cloudflare_account_token.this.value) : cloudflare_account_token.this.value
  password_wo_version = time_rotating.this.unix

  section_map = {
    meta = {
      field_map = merge(
        {
          account_id = { type = "STRING", value = var.account_id }
          token_id   = { type = "STRING", value = cloudflare_account_token.this.id }
          expires_on = { type = "STRING", value = cloudflare_account_token.this.expires_on }
          managed_by = { type = "STRING", value = "clusterkit terraform/cloudflare/credentials" }
        },
        var.r2_s3 ? {
          endpoint = { type = "URL", value = "https://${var.account_id}.r2.cloudflarestorage.com" }
        } : {}
      )
    }
  }
}
