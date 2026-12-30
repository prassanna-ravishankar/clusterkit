# Enable required Google Cloud APIs
resource "google_project_service" "required_apis" {
  for_each = toset([
    "iam.googleapis.com",                  # IAM
    "cloudresourcemanager.googleapis.com", # Resource Manager
    "sqladmin.googleapis.com",             # Cloud SQL Admin
    "artifactregistry.googleapis.com",     # Artifact Registry
  ])

  service            = each.value
  disable_on_destroy = false
}

# Cloudflare zone security settings: HTTPS enforcement and TLS hardening.
# Worker zones have no origin and stay Full (Strict); feedforward.space (Cloudflare
# Pages) gets Full. Per-domain overrides (e.g. HTTP/3 off for SSE) via
# var.cloudflare_domain_settings. One resource per (zone, setting): provider v5
# replaced cloudflare_zone_settings_override.
locals {
  zone_settings = merge([
    for domain, zone_id in local.cloudflare_zone_ids : {
      for setting, value in {
        ssl              = domain == "feedforward.space" ? "full" : "strict"
        always_use_https = "on"
        min_tls_version  = "1.2"
        tls_1_3          = "on"
        http3            = lookup(lookup(var.cloudflare_domain_settings, domain, {}), "http3", "on")
      } : "${domain}/${setting}" => { zone_id = zone_id, setting = setting, value = value }
    }
  ]...)
}

resource "cloudflare_zone_setting" "zone" {
  for_each = local.zone_settings

  zone_id    = each.value.zone_id
  setting_id = each.value.setting
  value      = each.value.value
}

# Shared Cloud SQL instance. Nothing connects to it since GKE went; it is kept
# until its final export is confirmed and Prass approves deleting it.
module "cloudsql" {
  source = "./modules/cloudsql-instance"

  project_id       = var.project_id
  instance_name    = var.cloudsql_instance_name
  region           = var.region
  database_version = "POSTGRES_16"
  tier             = "db-f1-micro"

  ipv4_enabled    = true
  private_network = null

  backup_enabled                 = true
  backup_start_time              = "03:00"
  point_in_time_recovery_enabled = false
  transaction_log_retention_days = 1 # Minimum — PITR is disabled, no need to retain

  maintenance_window_day          = 7
  maintenance_window_hour         = 3
  maintenance_window_update_track = "stable"

  max_connections     = "100"
  deletion_protection = true

  databases = var.cloudsql_databases
  users     = var.cloudsql_users

  depends_on = [google_project_service.required_apis]
}

resource "google_logging_project_bucket_config" "default" {
  project        = var.project_id
  location       = "global"
  bucket_id      = "_Default"
  retention_days = 7
}

moved {
  from = module.logging.google_logging_project_bucket_config.default
  to   = google_logging_project_bucket_config.default
}

# The cluster and its Gateway are deleted by hand first (see the pull request),
# so applying this can never delete a running cluster. Terraform only forgets them.
removed {
  from = module.gke

  lifecycle {
    destroy = false
  }
}

removed {
  from = module.gateway

  lifecycle {
    destroy = false
  }
}
