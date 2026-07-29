variable "allowed_domains" {
  description = "List of domains for which certificates can be requested."
  type        = list(string)
  default     = []
}

variable "allow_any_name" {
  description = "Whether to allow any common name, ignoring allowed_domains. Keep false."
  type        = bool
  default     = false
}

variable "allow_bare_domains" {
  description = "Whether to allow the bare domains specified in allowed_domains."
  type        = bool
  default     = false
}

variable "allow_glob_domains" {
  description = "Whether to allow glob patterns in allowed_domains. Keep false unless the request asks for it."
  type        = bool
  default     = false
}

variable "allow_ip_sans" {
  description = "Whether requesters may include IP Subject Alternative Names. Defaults to false (the Vault default is true)."
  type        = bool
  default     = false
}

variable "allow_localhost" {
  description = "Whether certificates may be issued for localhost/localdomain. Defaults to false (the Vault default is true)."
  type        = bool
  default     = false
}

variable "allow_subdomains" {
  description = "Whether to allow subdomains of allowed_domains."
  type        = bool
  default     = false
}

variable "allow_wildcard_certificates" {
  description = "Whether wildcard certificates may be issued. Defaults to false (the Vault default is true)."
  type        = bool
  default     = false
}

variable "backend" {
  description = "Mount path of the PKI secrets engine this role belongs to."
  type        = string
}

variable "client_flag" {
  description = "Whether issued certificates are valid for client authentication. Defaults to false (the Vault default is true)."
  type        = bool
  default     = false
}

variable "enforce_hostnames" {
  description = "Whether to require valid hostnames for common names and DNS SANs."
  type        = bool
  default     = true
}

variable "generate_lease" {
  description = "Whether to generate a Vault lease for issued certificates."
  type        = bool
  default     = false
}

variable "key_bits" {
  description = "Number of bits for the generated key (e.g. 2048, 4096 for RSA; 256 for EC)."
  type        = number
  default     = 256

  validation {
    condition     = contains([224, 256, 384, 521, 2048, 3072, 4096, 8192], var.key_bits)
    error_message = "key_bits must be one of 224, 256, 384, 521 (ec) or 2048, 3072, 4096, 8192 (rsa)."
  }
}

variable "key_type" {
  description = "Key algorithm for issued certificates: rsa, ec, ed25519, or any."
  type        = string
  default     = "ec"

  validation {
    condition     = contains(["rsa", "ec", "ed25519", "any"], var.key_type)
    error_message = "key_type must be one of: rsa, ec, ed25519, any."
  }
}

variable "issuer_ref" {
  description = "Reference to the named issuer to use for this role. Defaults to the mount's default issuer."
  type        = string
  default     = "default"
}

variable "max_ttl" {
  description = "Maximum TTL for certificates issued by this role (e.g. 168h)."
  type        = string
  default     = "168h"

  validation {
    condition     = can(regex("^[0-9]+[smhd]?$", var.max_ttl))
    error_message = "max_ttl must be a Vault duration such as 168h, 30m or a plain number of seconds."
  }
}

variable "ttl" {
  description = "Default TTL for certificates issued by this role when not specified at request time (e.g. 24h). Must be <= max_ttl."
  type        = string
  default     = "24h"

  validation {
    condition     = can(regex("^[0-9]+[smhd]?$", var.ttl))
    error_message = "ttl must be a Vault duration such as 24h, 30m or a plain number of seconds."
  }
}

variable "name" {
  description = "Name of the PKI role."
  type        = string
}

variable "no_store" {
  description = "Whether to not store certificates in the Vault storage backend."
  type        = bool
  default     = false
}

variable "server_flag" {
  description = "Whether issued certificates are valid for server authentication."
  type        = bool
  default     = true
}
