variable "account_id" {
  description = "Cloudflare account that owns every token minted here"
  type        = string
  default     = "44de3741e899093fa63d8486dd17bf6d"
}

variable "hermes_vault_id" {
  description = "1Password vault (Hermes) that receives token items"
  type        = string
  default     = "kr3umaqhu7lxm5gfu6trg6gbkq"
}
