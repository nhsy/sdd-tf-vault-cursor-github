terraform {
  required_version = ">= 1.5.0"

  required_providers {
    vault = {
      source  = "hashicorp/vault"
      version = "~> 4.5"
    }
  }
}

# No provider block: the Vault provider reads VAULT_ADDR and VAULT_TOKEN from the
# environment. Export them (task up does this from .tmp/platform-state) rather
# than threading credentials through Terraform variables and state.

# Vault dev mode enables KV v2 at secret/ by default; platform layer uses that mount.

# ---------------------------------------------------------------------------
# Root CA (Vault-managed, internal — suitable for local demo)
# ---------------------------------------------------------------------------

resource "vault_mount" "pki" {
  path                      = var.pki_root_path
  type                      = "pki"
  description               = "Platform root CA"
  default_lease_ttl_seconds = 86400
  max_lease_ttl_seconds     = 315360000 # 10 years
}

resource "vault_pki_secret_backend_root_cert" "root" {
  backend              = vault_mount.pki.path
  type                 = "internal"
  common_name          = var.pki_root_common_name
  ttl                  = "87600h"
  format               = "pem"
  private_key_format   = "der"
  key_type             = "rsa"
  key_bits             = 4096
  exclude_cn_from_sans = true
}

resource "vault_pki_secret_backend_config_urls" "root" {
  backend                 = vault_mount.pki.path
  issuing_certificates    = ["${var.pki_url_base}/v1/${vault_mount.pki.path}/ca"]
  crl_distribution_points = ["${var.pki_url_base}/v1/${vault_mount.pki.path}/crl"]

  depends_on = [vault_pki_secret_backend_root_cert.root]
}

# ---------------------------------------------------------------------------
# Intermediate CA (signed by the Vault-managed root)
# ---------------------------------------------------------------------------

resource "vault_mount" "pki_int" {
  path                      = var.pki_int_path
  type                      = "pki"
  description               = "Platform intermediate CA"
  default_lease_ttl_seconds = 86400
  max_lease_ttl_seconds     = 15768000 # 6 months
}

resource "vault_pki_secret_backend_intermediate_cert_request" "int" {
  backend     = vault_mount.pki_int.path
  type        = "internal"
  common_name = var.pki_int_common_name
  key_type    = "rsa"
  key_bits    = 4096
}

resource "vault_pki_secret_backend_root_sign_intermediate" "int" {
  backend              = vault_mount.pki.path
  csr                  = vault_pki_secret_backend_intermediate_cert_request.int.csr
  common_name          = var.pki_int_common_name
  exclude_cn_from_sans = true
  ttl                  = "43800h"
  format               = "pem_bundle"
}

resource "vault_pki_secret_backend_intermediate_set_signed" "int" {
  backend     = vault_mount.pki_int.path
  certificate = vault_pki_secret_backend_root_sign_intermediate.int.certificate
}

resource "vault_pki_secret_backend_config_urls" "int" {
  backend                 = vault_mount.pki_int.path
  issuing_certificates    = ["${var.pki_url_base}/v1/${vault_mount.pki_int.path}/ca"]
  crl_distribution_points = ["${var.pki_url_base}/v1/${vault_mount.pki_int.path}/crl"]

  depends_on = [vault_pki_secret_backend_intermediate_set_signed.int]
}
