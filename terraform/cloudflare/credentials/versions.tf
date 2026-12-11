# Cloudflare credentials: every Cloudflare API token (runner, deploy, R2 S3)
# is minted here and written to 1Password Hermes. Nothing else lives here.
# Plan: ~/notes-vault/projects/clusterkit/cloudflare-iac-plan.md
#
# State holds token values. It lives in its own bucket, encrypted with a
# customer-supplied key (GOOGLE_ENCRYPTION_KEY). Bootstrap with
# scripts/bootstrap_cf_state.py; always run through scripts/cf_tf.py, which
# supplies the key and the minter token (T1) from 1Password.

terraform {
  required_version = ">= 1.11" # write-only arguments (password_wo)

  backend "gcs" {
    bucket = "tf-state-baldmaninc-cf"
    prefix = "cloudflare/credentials"
  }

  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.0"
    }
    onepassword = {
      source  = "1Password/onepassword"
      version = "~> 3.0"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.12"
    }
  }
}

# Reads CLOUDFLARE_API_TOKEN (T1, the dashboard-made minter) from cf_tf.py.
provider "cloudflare" {}

# Authenticates through the 1Password Go SDK with OP_SERVICE_ACCOUNT_TOKEN.
provider "onepassword" {}
