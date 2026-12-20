resource "cloudflare_d1_database" "registry" {
  account_id            = var.account_id
  name                  = var.d1_name
  primary_location_hint = var.d1_location_hint
  # Explicit default: left unset, provider v5 proposes a no-op update every plan.
  read_replication = { mode = "disabled" }

  lifecycle {
    prevent_destroy = true
  }
}

# Keep private moderation data out of the public-listing shadow. Bind this
# database only to the production candidate after its import is verified.
resource "cloudflare_d1_database" "private_registry" {
  account_id            = var.account_id
  name                  = "a2a-registry-private"
  primary_location_hint = var.d1_location_hint
  read_replication      = { mode = "disabled" }

  lifecycle {
    prevent_destroy = true
  }
}

resource "cloudflare_queue" "health" {
  account_id = var.account_id
  queue_name = var.health_queue_name
}

# Dead-letter queue for health batches that exhaust retries. The consumer's
# dead_letter_queue setting is wrangler's (it is part of the consumer).
resource "cloudflare_queue" "health_dlq" {
  account_id = var.account_id
  queue_name = "${var.health_queue_name}-dlq"
}
