output "token_id" {
  description = "Token ID (for R2 tokens this is also the S3 access key id)"
  value       = cloudflare_account_token.this.id
}

output "expires_on" {
  description = "Hard expiry of the current token"
  value       = cloudflare_account_token.this.expires_on
}

output "item_reference" {
  description = "1Password reference consumers read the secret from"
  value       = "op://Hermes/${var.item_title}/password"
}
