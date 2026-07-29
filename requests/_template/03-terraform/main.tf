terraform {
  required_version = ">= 1.5.0"

  required_providers {
    vault = {
      source  = "hashicorp/vault"
      version = "~> 4.5"
    }
  }
}

# The Vault provider reads VAULT_ADDR and VAULT_TOKEN from the environment, so no
# provider block or credential variables are needed here.

module "service_onboard" {
  source = "../../../terraform/modules/vault-service-onboard"

  service_name       = "SERVICE_NAME"
  team               = "TEAM"
  secret_paths       = ["config", "db"]
  allowed_domains    = ["SERVICE_NAME.example.com"]
  allow_bare_domains = true
  allow_subdomains   = false
  pki_mount_path     = "pki-int"
  kv_mount_path      = "secret"
}

output "policy_name" {
  value = module.service_onboard.policy_name
}

output "pki_role_name" {
  value = module.service_onboard.pki_role_name
}

output "secret_paths" {
  value = module.service_onboard.secret_paths
}
