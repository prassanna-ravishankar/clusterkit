# repowire's Cloudflare resources: Worker routes, the native relay's D1 and KV,
# and the legacy Go relay's R2 replicas. wrangler (repowire repo) owns the
# Workers, DOs, bindings and secrets. The relay and /d/ stub live under
# relay-native/ and the web and docs sites under deploy/sites/. The legacy
# Go deployments were retired on 2026-12-29. Keep both replica buckets.
# Run through scripts/cf_tf.py (CSEK state key + T2 from 1Password).

terraform {
  required_version = ">= 1.11"

  backend "gcs" {
    bucket = "tf-state-baldmaninc-cf"
    prefix = "projects/repowire/cloudflare"
  }

  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.0"
    }
  }
}

# Reads CLOUDFLARE_API_TOKEN (T2, terraform-cf-resources) from cf_tf.py.
provider "cloudflare" {}

variable "account_id" {
  description = "Cloudflare account"
  type        = string
  default     = "44de3741e899093fa63d8486dd17bf6d"
}
