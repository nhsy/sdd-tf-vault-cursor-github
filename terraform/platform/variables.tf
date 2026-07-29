variable "vault_addr" {
  type        = string
  description = "Base URL published in issued certificates for the CA and CRL endpoints. Not provider configuration; the provider authenticates from the environment. scripts/apply-platform.sh defaults this to VAULT_ADDR so published URLs match the Vault applied against — override it where the client-facing URL differs from the operator's address."
  default     = "http://127.0.0.1:8200"

  # The value is concatenated with "/v1/<mount>/ca", so a trailing slash or path
  # yields a URL that clients cannot fetch the CA or CRL from.
  validation {
    condition     = can(regex("^https?://[^/]+$", var.vault_addr))
    error_message = "vault_addr must be scheme://host[:port] with no trailing slash or path, e.g. https://vault.example.com:8200."
  }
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
