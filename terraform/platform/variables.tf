# Provider credentials are not variables: the Vault provider reads VAULT_ADDR and
# VAULT_TOKEN from the environment, which keeps the token out of Terraform state.
variable "pki_url_base" {
  type        = string
  description = "Base URL published in issued certificates for the CA and CRL endpoints. In a real deployment this is the client-facing Vault URL, which need not equal the VAULT_ADDR an operator applies from."
  default     = "http://127.0.0.1:8200"
}

variable "pki_root_path" {
  type        = string
  description = "Mount path for the Vault-managed root CA"
  default     = "pki"
}

variable "pki_int_path" {
  type        = string
  description = "Mount path for the Vault-managed intermediate CA"
  default     = "pki-int"
}

variable "pki_root_common_name" {
  type        = string
  description = "Common name for the root CA certificate"
  default     = "Platform Root CA"
}

variable "pki_int_common_name" {
  type        = string
  description = "Common name for the intermediate CA certificate"
  default     = "Platform Intermediate CA"
}
