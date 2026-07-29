terraform {
  required_version = ">= 1.5.0"

  required_providers {
    vault = {
      source  = "hashicorp/vault"
      version = "~> 4.5"
    }
  }
}

provider "vault" {
  address = var.vault_addr
  token   = var.vault_token
}

resource "vault_auth_backend" "kubernetes" {
  type = "kubernetes"
  path = var.kubernetes_auth_path
}

# Vault dev mode enables KV v2 at secret/ by default; platform layer uses that mount.
# Kubernetes auth backend config (CA cert, token reviewer JWT) requires a live cluster
# and is omitted for local dev. Request modules can still create auth roles.
