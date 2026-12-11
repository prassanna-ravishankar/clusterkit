terraform {
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.0"
    }
  }
}

resource "cloudflare_dns_record" "records" {
  for_each = { for r in var.records : coalesce(r.key, r.name) => r }

  zone_id  = var.zone_id
  name     = each.value.name
  content  = each.value.content
  type     = each.value.type
  proxied  = each.value.proxied
  ttl      = each.value.proxied ? 1 : each.value.ttl
  priority = each.value.priority
}

# Provider v5 renamed cloudflare_record; state moves, records are untouched.
moved {
  from = cloudflare_record.records
  to   = cloudflare_dns_record.records
}
