terraform {
  required_version = ">= 1.5.0"

  required_providers {
    vault = {
      source  = "hashicorp/vault"
      version = "~> 4.5"
    }
  }
}

variable "vault_addr" {
  type        = string
  description = "Vault API address"
  default     = "http://127.0.0.1:8200"
}

variable "vault_token" {
  type        = string
  description = "Vault token (dev mode only)"
  default     = "root"
  sensitive   = true
}

provider "vault" {
  address = var.vault_addr
  token   = var.vault_token
}

module "service_onboard" {
  source = "../../../terraform/modules/vault-service-onboard"

  service_name       = "payments-api"
  team               = "payments"
  secret_paths       = ["config", "db"]
  allowed_domains    = ["payments-api.example.com"]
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
