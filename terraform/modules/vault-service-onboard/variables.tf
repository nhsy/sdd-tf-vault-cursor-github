variable "service_name" {
  type        = string
  description = "Name of the service being onboarded (e.g. pki-role-helloworld)"
}

variable "team" {
  type        = string
  description = "Team owning the service (e.g. platform)"
}

variable "secret_paths" {
  type        = list(string)
  description = "Secret path suffixes under teams/{team}/{service_name}/ (e.g. [\"config\", \"db\"])"
}

variable "allowed_domains" {
  type        = list(string)
  description = "Domains for which the PKI role may issue certificates"
}

variable "allow_bare_domains" {
  type        = bool
  description = "Whether to allow bare domains in allowed_domains"
  default     = true
}

variable "allow_subdomains" {
  type        = bool
  description = "Whether to allow subdomains of allowed_domains"
  default     = false
}

variable "allow_localhost" {
  type        = bool
  description = "Whether certificates may be issued for localhost/localdomain (Vault defaults this to true)"
  default     = false
}

variable "allow_ip_sans" {
  type        = bool
  description = "Whether requesters may include IP Subject Alternative Names (Vault defaults this to true)"
  default     = false
}

variable "allow_wildcard_certificates" {
  type        = bool
  description = "Whether wildcard certificates may be issued (Vault defaults this to true)"
  default     = false
}

variable "server_flag" {
  type        = bool
  description = "Whether issued certificates are valid for server authentication"
  default     = true
}

variable "client_flag" {
  type        = bool
  description = "Whether issued certificates are valid for client authentication (Vault defaults this to true)"
  default     = false
}

variable "pki_mount_path" {
  type        = string
  description = "Mount path of the intermediate PKI secrets engine"
  default     = "pki-int"
}

variable "kv_mount_path" {
  type        = string
  description = "KV v2 mount path (from platform outputs)"
  default     = "secret"
}

variable "cert_ttl" {
  type        = string
  description = "Default TTL for certificates issued by the PKI role"
  default     = "24h"
}

variable "cert_max_ttl" {
  type        = string
  description = "Maximum TTL for certificates issued by the PKI role"
  default     = "168h"
}

variable "key_type" {
  type        = string
  description = "Key algorithm for issued certificates: rsa, ec, or any"
  default     = "ec"
}

variable "key_bits" {
  type        = number
  description = "Key bits for issued certificates (e.g. 256 for EC)"
  default     = 256
}

variable "generate_lease" {
  type        = bool
  description = "Whether Vault generates a lease for issued certificates"
  default     = false
}

variable "no_store" {
  type        = bool
  description = "Whether to skip storing issued certificates in the Vault storage backend"
  default     = false
}
