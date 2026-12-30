terraform {
  required_version = ">= 1.10.0"

  # Remote state in GCS — create bucket first with scripts/bootstrap-backend.sh
  # Then run: terraform init -migrate-state
  backend "gcs" {
    bucket = "tf-state-baldmaninc"
    prefix = "clusterkit/root"
  }

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.0"
    }
  }
}

provider "cloudflare" {
  # Reads CLOUDFLARE_API_TOKEN from environment (via direnv + .env)
}
