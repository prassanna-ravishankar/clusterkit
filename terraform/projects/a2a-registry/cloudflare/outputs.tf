# Copy into a2a-registry cloudflare/wrangler.jsonc.
output "wrangler" {
  description = "Values to pin in wrangler.jsonc"
  value = {
    private_d1_name  = cloudflare_d1_database.private_registry.name
    private_d1_id    = cloudflare_d1_database.private_registry.uuid
    d1_database_name = cloudflare_d1_database.registry.name
    d1_database_id   = cloudflare_d1_database.registry.uuid
    queue            = cloudflare_queue.health.queue_name
    dead_letter      = cloudflare_queue.health_dlq.queue_name
  }
}
