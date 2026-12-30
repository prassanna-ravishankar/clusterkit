# IDs and 1Password references only. Never a token value.
output "tokens" {
  description = "Token id, expiry and 1Password reference per minted token"
  value = {
    for k, m in {
      terraform-cf-resources       = module.terraform_cf_resources
      billing-read                 = module.billing_read
      bananagraph-deploy           = module.bananagraph_deploy
      static-sites-deploy          = module.static_sites_deploy
      a2a-registry-deploy          = module.a2a_registry_deploy
      a2a-registry-d1-read         = module.a2a_registry_d1_read
      repowire-relay-shadow-deploy = module.repowire_relay_shadow_deploy
      repowire-relay-shadow-r2     = module.repowire_relay_shadow_r2
      repowire-relay-deploy        = module.repowire_relay_deploy
      repowire-sites-deploy        = module.repowire_sites_deploy
      repowire-relay-r2            = module.repowire_relay_r2
      webwhen-shadow-deploy        = module.webwhen_shadow_deploy
      webwhen-dev-ai-gateway       = module.webwhen_dev_ai_gateway
    } : k => { id = m.token_id, expires_on = m.expires_on, item = m.item_reference }
  }
}
