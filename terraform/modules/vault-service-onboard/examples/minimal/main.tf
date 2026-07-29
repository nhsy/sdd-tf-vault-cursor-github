terraform {
  required_version = ">= 1.5.0"

  required_providers {
    vault = {
      source  = "hashicorp/vault"
      version = "~> 4.5"
    }
  }
}

variable "service_name" {
  type = string
}

variable "team" {
  type = string
}

variable "secret_paths" {
  type = list(string)
}

variable "allowed_domains" {
  type = list(string)
}

variable "allow_bare_domains" {
  type    = bool
  default = true
}

variable "allow_subdomains" {
  type    = bool
  default = false
}

variable "pki_mount_path" {
  type    = string
  default = "pki-int"
}

variable "kv_mount_path" {
  type    = string
  default = "secret"
}

variable "vault_addr" {
  type = string
}

variable "vault_token" {
  type      = string
  sensitive = true
}

provider "vault" {
  address = var.vault_addr
  token   = var.vault_token
}

module "under_test" {
  source = "../../"

  service_name       = var.service_name
  team               = var.team
  secret_paths       = var.secret_paths
  allowed_domains    = var.allowed_domains
  allow_bare_domains = var.allow_bare_domains
  allow_subdomains   = var.allow_subdomains
  pki_mount_path     = var.pki_mount_path
  kv_mount_path      = var.kv_mount_path
}

output "policy_name" {
  value = module.under_test.policy_name
}

output "pki_role_name" {
  value = module.under_test.pki_role_name
}

output "secret_paths" {
  value = module.under_test.secret_paths
}
