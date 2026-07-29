variable "vault_addr" {
  type        = string
  description = "Vault API address"
  default     = "http://127.0.0.1:8200"
}

variable "vault_token" {
  type        = string
  description = "Vault root token (dev mode only)"
  default     = "root"
  sensitive   = true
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
