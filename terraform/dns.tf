# Cloudflare DNS Records
#
# Terraform owns: the 7 gateway apex A records (below), the www records of
# agentstatuscodes.org and commonobligations.org, Worker hostnames, and the
# non-gateway records (email, verification, Pages). Every gateway A record here
# takes the static IP from module.networking, so a new IP moves them all.
# ExternalDNS owns the other gateway subdomains (from HTTPRoutes).

# Look up zone IDs dynamically from domain names
data "cloudflare_zones" "managed" {
  status    = "active"
  max_items = 100
}

locals {
  cloudflare_zone_ids = {
    for zone in data.cloudflare_zones.managed.result :
    zone.name => zone.id
    if contains(var.cloudflare_domains, zone.name)
  }
}

# torale.ai
module "dns_torale" {
  source  = "./modules/cloudflare-dns"
  zone_id = local.cloudflare_zone_ids["torale.ai"]

  records = [
    # Clerk authentication: rotated to webwhen.ai at T-0 cutover. Records removed.
    # Resend (transactional email via SES): rotated to webwhen.ai at T-0 cutover. Records removed.

    # Google Workspace
    { name = "app", content = "ghs.googlehosted.com", type = "CNAME" },
    # mx-google MX record managed by Cloudflare Email Routing — not Terraform.

    # Email authentication
    { key = "txt-dmarc", name = "_dmarc", content = "v=DMARC1; p=none; rua=mailto:me@prassanna.io", type = "TXT" },
    { key = "txt-google-dkim", name = "google._domainkey", content = "v=DKIM1; k=rsa; p=MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAjhJ0mrKtg15mrSUCXK8kp7+20IJOMFc3TSS+F4p0DuGklsJ/CCOt3siFxjwbVYOc22auf8HtALUqh80p2gEIFzbkbKcYGWWCgG+grecNZZBZvG3igAwRukmmlNY0eImxr4iWZsxP2/LLYxzCj295lQUJ0DXV51QlldccTUwvvAXx+qkVnRUb5o0Ejx5ZCM7SWSut/a/wvuiPjEHZ48MwTSax7Qi5MQurLadRjAWS/LBhvv6i/RbhApidiAGbFQEf+9s9QgodXTQQ0hoDpXlhrZ5pfJb4oqhN+DhnxiJSbdu4dya9mNkvs+8a2WtIqQvdtPLu7G9VwxWQKaIeFqERyQIDAQAB", type = "TXT" },

    # Google site verification
    { key = "txt-google-verify", name = "torale.ai", content = "google-site-verification=cJcMetAHB1YEXVfvXUkgt_WvknMimyDOs9L5lew61P4", type = "TXT" },
  ]
}

# webwhen.ai (rebrand target for torale.ai)
# Gateway A records: the apex is cloudflare_dns_record.gateway_apex; www, api and docs are ExternalDNS's.
# Google Workspace records will be added once that service is onboarded for webwhen.ai.
module "dns_webwhen" {
  source  = "./modules/cloudflare-dns"
  zone_id = local.cloudflare_zone_ids["webwhen.ai"]

  records = [
    # mail.webwhen.ai (Email Sending subdomain, projects/torale/cloudflare): its 6
    # records (3 bounce MX, SPF and DKIM on cf-bounce.mail, DMARC p=reject) are
    # created and managed by Cloudflare when the subdomain is created. Not here.

    # Clerk authentication (webwhen.ai is now Clerk primary domain; instance id 7o0ix56d85sc)
    { name = "clerk", content = "frontend-api.clerk.services", type = "CNAME" },
    { name = "accounts", content = "accounts.clerk.services", type = "CNAME" },
    { name = "clkmail", content = "mail.7o0ix56d85sc.clerk.services", type = "CNAME" },
    { name = "clk._domainkey", content = "dkim1.7o0ix56d85sc.clerk.services", type = "CNAME" },
    { name = "clk2._domainkey", content = "dkim2.7o0ix56d85sc.clerk.services", type = "CNAME" },

    # Resend (transactional email via SES)
    { key = "mx-ses", name = "send", content = "feedback-smtp.eu-west-1.amazonses.com", type = "MX", priority = 10 },
    { key = "txt-send-spf", name = "send", content = "v=spf1 include:amazonses.com ~all", type = "TXT" },
    { key = "txt-resend-dkim", name = "resend._domainkey", content = "p=MIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQDJ9eI0XiKY4a69rClbm4APfnVw1x5yUO5Rg/X5rjZ6TYlnITXlPq6qWp91bGInAavDbeLzELgHLNm0rJ//rTdZFmVbhpD2qB/ES7CLZygwyeuRZIljllMgDFO60Zvn+GLesh2p34ZeXg9EOni1M/pgbVzSSN7fTaaPe5ck2Jqa1QIDAQAB", type = "TXT" },
  ]
}

# bananagraph.com
# The apex A record is cloudflare_dns_record.gateway_apex; www and api are ExternalDNS's.
module "dns_bananagraph" {
  source  = "./modules/cloudflare-dns"
  zone_id = local.cloudflare_zone_ids["bananagraph.com"]

  records = [
    # Clerk authentication (production instance id i4f3oa2pudnq). DNS only: Clerk needs them unproxied.
    { name = "clerk.bananagraph.com", content = "frontend-api.clerk.services", type = "CNAME" },
    { name = "accounts.bananagraph.com", content = "accounts.clerk.services", type = "CNAME" },
    { name = "clkmail.bananagraph.com", content = "mail.i4f3oa2pudnq.clerk.services", type = "CNAME" },
    { name = "clk._domainkey.bananagraph.com", content = "dkim1.i4f3oa2pudnq.clerk.services", type = "CNAME" },
    { name = "clk2._domainkey.bananagraph.com", content = "dkim2.i4f3oa2pudnq.clerk.services", type = "CNAME" },
  ]
}

# Preserve the proxied apex in place as the Worker takes over from GKE.
moved {
  from = cloudflare_dns_record.gateway_apex["a2aregistry.org"]
  to   = module.dns_a2aregistry.cloudflare_dns_record.records["apex-worker"]
}

# a2aregistry.org
module "dns_a2aregistry" {
  source  = "./modules/cloudflare-dns"
  zone_id = local.cloudflare_zone_ids["a2aregistry.org"]

  records = [
    # Email Routing MX/DKIM records are managed by Cloudflare Email Routing — not Terraform.
    # Originless hostnames. The registry state owns Access and the Worker routes.
    { key = "apex-worker", name = "a2aregistry.org", content = "192.0.2.1", type = "A", proxied = true },
    { key = "www-worker", name = "www.a2aregistry.org", content = "192.0.2.1", type = "A", proxied = true },
    { key = "hello-worker", name = "hello.a2aregistry.org", content = "192.0.2.1", type = "A", proxied = true },
    { key = "admin-worker", name = "admin.a2aregistry.org", content = "192.0.2.1", type = "A", proxied = true },

    # Verification TXT records
    { key = "txt-google-verify", name = "a2aregistry.org", content = "google-site-verification=mEA3Y3qH_-_X9XAKFblpLkMBLS80K8k3R0ELczDZmRo", type = "TXT" },
  ]
}

# feedforward.space
module "dns_feedforward" {
  source  = "./modules/cloudflare-dns"
  zone_id = local.cloudflare_zone_ids["feedforward.space"]

  records = [
    # Cloudflare Pages
    { key = "root", name = "feedforward.space", content = "spotify-redirect.pages.dev", type = "CNAME", proxied = true },

    # Email Routing MX/DKIM/SPF records are managed by Cloudflare Email Routing — not Terraform.
  ]
}

# agentstatuscodes.org
# www is an edge-only hostname: no HTTPRoute/pod backs it. The proxied A record
# gives Cloudflare something to answer for, and the redirect in
# projects/static-sites/cloudflare sends www → apex before it reaches an origin.
module "dns_agentstatuscodes" {
  source  = "./modules/cloudflare-dns"
  zone_id = local.cloudflare_zone_ids["agentstatuscodes.org"]

  records = [
    { key = "www", name = "www.agentstatuscodes.org", content = module.networking.static_ip_address, type = "A", proxied = true },

    # Apex A record: cloudflare_dns_record.gateway_apex.
  ]
}

# commonobligations.org
# The app chart serves the www → apex redirect at the shared Gateway. This
# avoids requiring Cloudflare Rulesets permission from the DNS automation token.
# The apex A record is cloudflare_dns_record.gateway_apex.
module "dns_commonobligations" {
  source  = "./modules/cloudflare-dns"
  zone_id = local.cloudflare_zone_ids["commonobligations.org"]

  records = [
    { key = "www", name = "www.commonobligations.org", content = module.networking.static_ip_address, type = "A", proxied = true },

    # Apex A record: cloudflare_dns_record.gateway_apex.
  ]
}

# Repowire Workers own all three hosts. Keep proxied records and the
# original relative name of relay to avoid replacing live DNS.
moved {
  from = cloudflare_dns_record.gateway_apex["repowire.io"]
  to   = module.dns_repowire.cloudflare_dns_record.records["apex-worker"]
}

import {
  to = module.dns_repowire.cloudflare_dns_record.records["docs-worker"]
  id = "6e404d07f03aa873cbdeb88ad125ae51/0b86d65c757267ff40d8dab8dbbfb21b"
}

module "dns_repowire" {
  source  = "./modules/cloudflare-dns"
  zone_id = local.cloudflare_zone_ids["repowire.io"]

  records = [
    { key = "apex-worker", name = "repowire.io", content = "192.0.2.1", type = "A", proxied = true },
    { key = "docs-worker", name = "docs.repowire.io", content = "192.0.2.1", type = "A", proxied = true },
    { key = "relay", name = "relay", content = "192.0.2.1", type = "A", proxied = true },
  ]
}

# ExternalDNS's ownership TXT a-relay.repowire.io, adopted by #16, was deleted
# here (#21) after the native switch.

# The stale pre-v0.12 ExternalDNS apex ownership TXT records for repowire.io
# and bananagraph.com were imported and deleted here: their new-format name
# "a-<apex>" falls outside the zone, which made ExternalDNS force-update the
# apex A records on every sync. All gateway apexes now carry no ownership TXT.

# Gateway apex A records (#39). ExternalDNS can't own an apex here: its
# ownership TXT would be named a-<apex>, which is outside the zone. So
# Terraform owns all seven, adopted in place (same content, proxied, ttl).
# The app HTTPRoutes still list these hostnames; ExternalDNS (upsert-only)
# leaves records it doesn't own alone.
locals {
  gateway_apex_domains = toset([
    "agentdance.ai", "agentstatuscodes.org",
    "bananagraph.com", "commonobligations.org", "freetheclit.com",
    "torale.ai", "webwhen.ai",
  ])
}

resource "cloudflare_dns_record" "gateway_apex" {
  for_each = local.gateway_apex_domains

  zone_id = local.cloudflare_zone_ids[each.key]
  name    = each.key
  type    = "A"
  content = module.networking.static_ip_address
  proxied = true
  ttl     = 1
}
