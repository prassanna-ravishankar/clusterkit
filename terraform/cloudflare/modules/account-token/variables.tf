variable "account_id" {
  description = "Cloudflare account that owns the token"
  type        = string
}

variable "name" {
  description = "Token name as shown in the Cloudflare dashboard"
  type        = string
}

variable "policies" {
  description = "Allow policies: permission group IDs and the resources they apply to (resource string => \"*\")"
  type = list(object({
    permission_groups = list(string)
    resources         = map(string)
  }))
}

variable "vault_id" {
  description = "1Password vault ID that receives the item"
  type        = string
}

variable "item_title" {
  description = "1Password item title. Consumers read op://<vault>/<item_title>/password"
  type        = string
}

variable "rotation_days" {
  description = "Days between rotations"
  type        = number
  default     = 90
}

variable "grace_days" {
  description = "Days the token stays valid after its rotation date, if nobody applies"
  type        = number
  default     = 14
}

variable "r2_s3" {
  description = "Store R2 S3 credentials (username = access key id, password = secret) instead of the raw token"
  type        = bool
  default     = false
}
