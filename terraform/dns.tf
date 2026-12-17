# Cloudflare DNS Records — non-gateway records only
#
# Gateway A records are managed by ExternalDNS (creates proxied records from HTTPRoutes).
# This file manages: email (MX/DKIM/SPF), verification TXT, GitHub Pages, Cloudflare Pages.

# Look up zone IDs dynamically from domain names
data "cloudflare_zones" "managed" {
  filter {
    name   = ""
    status = "active"
  }
}

locals {
  cloudflare_zone_ids = {
    for zone in data.cloudflare_zones.managed.zones :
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
# Gateway A records (webwhen.ai, www, api, docs) are created by ExternalDNS via HTTPRoutes.
# Google Workspace records will be added once that service is onboarded for webwhen.ai.
module "dns_webwhen" {
  source  = "./modules/cloudflare-dns"
  zone_id = local.cloudflare_zone_ids["webwhen.ai"]

  records = [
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

# a2aregistry.org (gateway records managed by ExternalDNS, only verification TXT here)
module "dns_a2aregistry" {
  source  = "./modules/cloudflare-dns"
  zone_id = local.cloudflare_zone_ids["a2aregistry.org"]

  records = [
    # Email Routing MX/DKIM records are managed by Cloudflare Email Routing — not Terraform.
    # Workers hello AAAA record is read-only — not Terraform.
    # Gateway A records (a2aregistry.org, www.a2aregistry.org) managed by ExternalDNS via HTTPRoute.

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
# gives Cloudflare something to answer for, and the dynamic redirect below
# rewrites www → apex before the request ever reaches the Gateway.
module "dns_agentstatuscodes" {
  source  = "./modules/cloudflare-dns"
  zone_id = local.cloudflare_zone_ids["agentstatuscodes.org"]

  records = [
    { key = "www", name = "www.agentstatuscodes.org", content = "34.149.49.202", type = "A", proxied = true },

    # Apex A record managed by ExternalDNS via HTTPRoute.
  ]
}

# commonobligations.org
# The app chart serves the www → apex redirect at the shared Gateway. This
# avoids requiring Cloudflare Rulesets permission from the DNS automation token.
# The apex A record is owned by ExternalDNS from the app HTTPRoute.
module "dns_commonobligations" {
  source  = "./modules/cloudflare-dns"
  zone_id = local.cloudflare_zone_ids["commonobligations.org"]

  records = [
    { key = "www", name = "www.commonobligations.org", content = "34.149.49.202", type = "A", proxied = true },

    # Apex A record managed by ExternalDNS via HTTPRoute.
  ]
}

# repowire.io
# relay.repowire.io is served by a Cloudflare Worker route (#17,
# projects/repowire/cloudflare) since 2026-12-17. The GKE HTTPRoute and
# Service stay only as the rollback until the native relay switch. A Worker
# route only matches a proxied record, so Terraform owns this record (adopted
# in place from ExternalDNS by #16; the HTTPRoute carries
# external-dns.alpha.kubernetes.io/controller: clusterkit-terraform, so
# ExternalDNS ignores it). Content stays the Gateway IP while GKE is the
# rollback. At GKE retirement, before the static IP is released, it becomes
# 192.0.2.1 (originless, in place, still proxied; the Worker serves all).
# docs.repowire.io stays with ExternalDNS; the apex has no manager yet (#39).
# Names are zone-relative: on import the v4 provider reads "relay", and an
# FQDN here would force a replace (a delete + create gap).
module "dns_repowire" {
  source  = "./modules/cloudflare-dns"
  zone_id = local.cloudflare_zone_ids["repowire.io"]

  records = [
    { key = "relay", name = "relay", content = "34.149.49.202", type = "A", proxied = true },
  ]
}

# #16's import blocks (applied 2026-12-17) are kept until the v5 move (#20).
import {
  to = module.dns_repowire.cloudflare_record.records["relay"]
  id = "${local.cloudflare_zone_ids["repowire.io"]}/6cc2ba3df3a99995b986de3c20b94156"
}

# ExternalDNS ownership record for relay.repowire.io, imported by #16 only to
# be deleted through Terraform (#21, after the native switch); never edit it.
resource "cloudflare_record" "externaldns_owner_relay_repowire" {
  zone_id = local.cloudflare_zone_ids["repowire.io"]
  name    = "a-relay"
  type    = "TXT"
  content = "\"heritage=external-dns,external-dns/owner=clusterkit,external-dns/resource=httproute/clusterkit/repowire-relay\""
  ttl     = 1
}

import {
  to = cloudflare_record.externaldns_owner_relay_repowire
  id = "${local.cloudflare_zone_ids["repowire.io"]}/60eddcafc29ed61217f115ee860cdb78"
}

# The stale pre-v0.12 ExternalDNS apex ownership TXT records for repowire.io
# and bananagraph.com were imported and deleted here: their new-format name
# "a-<apex>" falls outside the zone, which made ExternalDNS force-update the
# apex A records on every sync. All gateway apexes now carry no ownership TXT.
