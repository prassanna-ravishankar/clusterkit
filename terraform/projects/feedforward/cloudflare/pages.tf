# Direct-upload project (no git source): deployments are not Terraform's.
resource "cloudflare_pages_project" "spotify_redirect" {
  account_id        = var.account_id
  name              = "spotify-redirect"
  production_branch = "main"

  lifecycle {
    prevent_destroy = true
  }
}

resource "cloudflare_pages_domain" "feedforward_space" {
  account_id   = var.account_id
  project_name = cloudflare_pages_project.spotify_redirect.name
  name         = "feedforward.space"

  lifecycle {
    prevent_destroy = true
  }
}

import {
  to = cloudflare_pages_project.spotify_redirect
  id = "${var.account_id}/spotify-redirect"
}

import {
  to = cloudflare_pages_domain.feedforward_space
  id = "${var.account_id}/spotify-redirect/feedforward.space"
}
