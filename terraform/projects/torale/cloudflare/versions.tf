# torale (webwhen) Cloudflare resources: the dev AI Gateway now; D1, R2 and the
# prod gateway join in their own PRs. wrangler (webwhen repo, cloudflare/webwhen/)
# owns scripts, DOs and bindings; this state owns the resources themselves.
# Run through scripts/cf_tf.py (CSEK state key + T2 from 1Password).

terraform {
  required_version = ">= 1.11"

  backend "gcs" {
    bucket = "tf-state-baldmaninc-cf"
    prefix = "projects/torale/cloudflare"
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
