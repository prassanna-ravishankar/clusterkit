# The admin console can update review notes without changing registry snapshots.
# Keep this binding off the public Worker and independent of registry imports.
resource "cloudflare_d1_database" "triage" {
  account_id            = var.account_id
  name                  = "a2a-registry-triage"
  primary_location_hint = var.d1_location_hint
  read_replication      = { mode = "disabled" }

  lifecycle {
    prevent_destroy = true
  }
}

output "triage_database_id" {
  value = cloudflare_d1_database.triage.uuid
}
