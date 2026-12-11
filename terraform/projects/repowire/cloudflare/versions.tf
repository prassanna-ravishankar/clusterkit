# repowire's Cloudflare resources: R2 buckets now, Worker routes at cutover.
# wrangler (repowire repo, deploy/cloudflare/) owns the Worker, the DO, the
# container and the bucket binding; this state owns the bucket itself.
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
