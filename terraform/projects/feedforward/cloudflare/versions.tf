# feedforward.space Cloudflare resources: the spotify-redirect Pages project,
# imported as it was made in the dashboard (2024-11-04). The zone's DNS record
# (feedforward.space CNAME spotify-redirect.pages.dev) stays in root dns.tf.
# Run through scripts/cf_tf.py (CSEK state key + T2 from 1Password).

terraform {
  required_version = ">= 1.11"

  backend "gcs" {
    bucket = "tf-state-baldmaninc-cf"
    prefix = "projects/feedforward/cloudflare"
  }

  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.30"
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
