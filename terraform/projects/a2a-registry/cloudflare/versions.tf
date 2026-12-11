# a2a-registry's Cloudflare resources: D1 and Queues now; Access for /admin
# once Zero Trust is enabled; Worker routes at cutover (Prass's go).
# wrangler (a2a-registry repo, cloudflare/) owns the Worker, crons, queue
# consumers/producers and the D1 schema (wrangler d1 migrations); this state
# owns the database and queue objects. Pin the IDs from `terraform output`
# into wrangler.jsonc so wrangler never provisions its own.
# Run through scripts/cf_tf.py (CSEK state key + T2 from 1Password).

terraform {
  required_version = ">= 1.11"

  backend "gcs" {
    bucket = "tf-state-baldmaninc-cf"
    prefix = "projects/a2a-registry/cloudflare"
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
