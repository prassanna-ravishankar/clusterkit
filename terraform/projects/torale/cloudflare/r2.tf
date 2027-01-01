# OpenNext incremental cache (ISR) for the webwhen frontend, one per
# environment. Private: no public access, custom domain or lifecycle rule.
resource "cloudflare_r2_bucket" "webwhen_next_cache" {
  account_id    = var.account_id
  name          = "webwhen-next-cache"
  location      = "ENAM"
  jurisdiction  = "default"
  storage_class = "Standard"
}

resource "cloudflare_r2_bucket" "webwhen_staging_next_cache" {
  account_id    = var.account_id
  name          = "webwhen-staging-next-cache"
  location      = "ENAM"
  jurisdiction  = "default"
  storage_class = "Standard"
}

# Final Cloud SQL export from before the GKE shutdown. Holds user data and
# nothing else. Private: no public access, custom domain, CORS, Worker binding
# or expiry rule. Objects are uploaded by hand, never through Terraform.
resource "cloudflare_r2_bucket" "webwhen_archive" {
  account_id    = var.account_id
  name          = "webwhen-archive"
  location      = "ENAM"
  jurisdiction  = "default"
  storage_class = "Standard"

  lifecycle {
    prevent_destroy = true
  }
}
