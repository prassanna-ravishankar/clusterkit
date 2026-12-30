variable "project_id" {
  description = "GCP project ID where resources will be created"
  type        = string

  validation {
    condition     = length(var.project_id) > 0
    error_message = "Project ID must not be empty"
  }
}

variable "region" {
  description = "GCP region for resources"
  type        = string
  default     = "us-central1"

  validation {
    condition     = can(regex("^[a-z]+-[a-z]+[0-9]$", var.region))
    error_message = "Region must be a valid GCP region format (e.g., us-central1)"
  }
}

# Cloud SQL Variables
variable "cloudsql_instance_name" {
  description = "Name of the shared Cloud SQL instance"
  type        = string
  default     = "clusterkit-db"
}

variable "cloudsql_databases" {
  description = "List of databases to create in the shared instance"
  type        = list(string)
  default     = []
}

variable "cloudsql_users" {
  description = "Database users and passwords for the shared instance"
  type = map(object({
    password = string
  }))
  default   = {}
  sensitive = true
}

# Per-domain Cloudflare setting overrides (merged on top of defaults)
variable "cloudflare_domain_settings" {
  description = "Per-domain Cloudflare zone setting overrides"
  type        = map(map(string))
  default     = {}
}

# All Cloudflare-managed domains
variable "cloudflare_domains" {
  description = "All domains managed in Cloudflare (zone IDs looked up automatically)"
  type        = list(string)
  default     = ["torale.ai", "bananagraph.com", "a2aregistry.org", "repowire.io", "feedforward.space", "agentdance.ai", "webwhen.ai", "freetheclit.com", "agentstatuscodes.org", "commonobligations.org"]
}
