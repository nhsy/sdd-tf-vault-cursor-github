resource "vault_pki_secret_backend_role" "default" {
  backend    = var.backend
  name       = var.name
  issuer_ref = var.issuer_ref

  allowed_domains    = var.allowed_domains
  allow_bare_domains = var.allow_bare_domains
  allow_subdomains   = var.allow_subdomains

  # The Vault provider defaults allow_localhost, allow_ip_sans and
  # allow_wildcard_certificates to true, which would let this role issue
  # certificates outside allowed_domains. Every name-matching flag is set
  # explicitly so the role can never be broader than its declared domains.
  allow_localhost             = var.allow_localhost
  allow_any_name              = var.allow_any_name
  allow_glob_domains          = var.allow_glob_domains
  allow_ip_sans               = var.allow_ip_sans
  allow_wildcard_certificates = var.allow_wildcard_certificates
  enforce_hostnames           = var.enforce_hostnames

  server_flag = var.server_flag
  client_flag = var.client_flag

  ttl            = var.ttl
  max_ttl        = var.max_ttl
  generate_lease = var.generate_lease
  no_store       = var.no_store
  key_type       = var.key_type
  key_bits       = var.key_bits

  lifecycle {
    precondition {
      condition = (
        (var.key_type == "rsa" && contains([2048, 3072, 4096, 8192], var.key_bits)) ||
        (var.key_type == "ec" && contains([224, 256, 384, 521], var.key_bits)) ||
        contains(["ed25519", "any"], var.key_type)
      )
      error_message = "key_bits ${var.key_bits} is not valid for key_type '${var.key_type}': use 2048/3072/4096/8192 for rsa or 224/256/384/521 for ec."
    }
  }
}
