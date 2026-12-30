# Generated images. Private: no public access or custom domain; the Worker
# serves them through its binding.
resource "cloudflare_r2_bucket" "assets" {
  account_id    = var.account_id
  name          = "bananagraph-assets"
  location      = "ENAM"
  jurisdiction  = "default"
  storage_class = "Standard"

  lifecycle {
    prevent_destroy = true
  }
}
