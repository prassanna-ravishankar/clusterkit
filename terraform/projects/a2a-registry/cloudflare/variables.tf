variable "account_id" {
  description = "Cloudflare account"
  type        = string
  default     = "44de3741e899093fa63d8486dd17bf6d"
}

# Names proposed by clusterkit; the a2a lane confirms before apply.
variable "d1_name" {
  description = "D1 database. One database: the shadow is loaded by the ETL and becomes production at cutover"
  type        = string
  default     = "a2a-registry"
}

variable "d1_location_hint" {
  description = "D1 primary location (wnam, enam, weur, eeur, apac, oc). Unset lets Cloudflare pick near the API caller, which is wherever terraform runs"
  type        = string
  default     = "enam"
}

variable "health_queue_name" {
  description = "Queue for health and conformance check batches (cron producer, consumer in the same Worker)"
  type        = string
  default     = "a2a-registry-health"
}
