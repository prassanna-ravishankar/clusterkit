# Permission group and zone IDs, by name. Hardcoded on purpose: the minter
# token (T1) holds only API Tokens and Account Settings, so it cannot look up
# zones, and permission group IDs are stable. Taken from
# GET /accounts/{id}/tokens/permission_groups and GET /zones on 2026-12-11.
# D1 Read from https://github.com/cloudflare/cloudflare-docs/issues/35560#issuecomment-7146110508

locals {
  pg = {
    billing_read                = "7cf72faf220841aabcfdfab81c43c4f6"
    account_settings_read       = "c1fde68c7bcc44588cbb6ddbc16d6480"
    workers_scripts_write       = "e086da7e2179491d91ee5f35b3ca210a"
    pages_read                  = "e247aedd66bd41cc9193af0213416666"
    workers_tail_read           = "05880cd1bdc24d8bae0be2136972816b"
    workers_observability_read  = "66c1ed49f4ed46098b75696a6d4ee3c9"
    workers_containers_write    = "bdbcd690c763475a985e8641dddc09f7"
    workers_r2_storage_write    = "bf7481a1826f439697cb59a20b22293e"
    r2_bucket_item_read         = "6a018a9f2fc74eb6b293b0c548f38b39"
    r2_bucket_item_write        = "2efd5506f9c8494dacb1fa10a3e7d5b6"
    d1_read                     = "192192df92ee43ac90f2aeeffce67e35"
    d1_write                    = "09b2857d1c31407795e75e3fed8617a1"
    email_sending_write         = "5df633d6b41c42bcaf5b4a62b9d14b64" # account scope
    workers_kv_storage_read     = "8b47d2786a534c08a1f94ee8f9f599ef"
    workers_kv_storage_write    = "f7f0eda5697f475c90846e879bab8666"
    queues_write                = "366f57075ffc42689627bcf8242a1b6d"
    access_apps_policies_write  = "1e13c5124ca64b72b1969a67e8829049" # account scope
    access_service_tokens_write = "a1c0fec57cf94af79479a6d827fa518c"
    notifications_write         = "c3c847c5802d4ce3ba00e3e97b3c8555"
    zone_read                   = "c8fed203ed3043cba015a93ad1616f1f"
    workers_routes_write        = "28f4b596e7d643029c524985477ae49a"
    dynamic_url_redirects_write = "74e1036f577a48528b78d2413b40538d"
    cache_purge                 = "e17beae8b8cb423a99b1730f21238bed"
    ai_gateway_read             = "4dc8917b4b40457d88d3035d5dadb054"
    ai_gateway_write            = "6c8a3737f07f46369c1ea1f22138daaf" # dashboard: "AI Gateway Edit"
    ai_gateway_run              = "644535f4ed854494a59cb289d634b257"
  }

  zone = {
    "bananagraph.com" = "af3f2b2569cbaa24a2a2175d84b5a016"
    "a2aregistry.org" = "9dbe037cf8e69ded608e718dd47c4d95"
    "repowire.io"     = "6e404d07f03aa873cbdeb88ad125ae51"
    "torale.ai"       = "643857070153106adc3aa071170d54fe"
    "webwhen.ai"      = "7fa3e0c710a8a413ecfe490f1a694894"
    # Static sites
    "agentdance.ai"         = "ce8389e46dfead41db9b3827698d1169"
    "agentstatuscodes.org"  = "98ea7711f2eb89150f5ca8eb4d9d98cc"
    "commonobligations.org" = "8f92c9ba946d8c0752c65de5e61311b9"
    "freetheclit.com"       = "4a47d7b69a61a9c99c52affc25233516"
  }

  account_resource = { "com.cloudflare.api.account.${var.account_id}" = "*" }

  zone_resource = { for name, id in local.zone : name => { "com.cloudflare.api.account.zone.${id}" = "*" } }
}
