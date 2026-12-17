# Cloudflare Email Sending for webwhen (replaces Novu/Resend after cutover).
# A subdomain, so the apex Email Routing MX and send.webwhen.ai (SES/Resend)
# stay untouched. Its DNS records (bounce MX, SPF, DKIM, DMARC) live in root
# terraform/dns.tf, which owns webwhen.ai DNS.
variable "webwhen_zone_id" {
  description = "webwhen.ai zone"
  type        = string
  default     = "7fa3e0c710a8a413ecfe490f1a694894"
}

resource "cloudflare_email_sending_subdomain" "webwhen_mail" {
  zone_id = var.webwhen_zone_id
  name    = "mail.webwhen.ai"

  lifecycle {
    prevent_destroy = true
  }
}

output "email_sending" {
  description = "Sending subdomain for the webwhen send_email binding"
  value = {
    subdomain          = cloudflare_email_sending_subdomain.webwhen_mail.name
    id                 = cloudflare_email_sending_subdomain.webwhen_mail.id
    dkim_selector      = cloudflare_email_sending_subdomain.webwhen_mail.dkim_selector
    return_path_domain = cloudflare_email_sending_subdomain.webwhen_mail.return_path_domain
  }
}
