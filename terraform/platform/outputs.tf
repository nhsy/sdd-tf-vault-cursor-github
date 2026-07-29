output "pki_url_base" {
  description = "Base URL published in issued certificates for CA and CRL endpoints"
  value       = var.pki_url_base
}

output "pki_root_path" {
  description = "Mount path of the Vault-managed root CA"
  value       = vault_mount.pki.path
}

output "pki_int_path" {
  description = "Mount path of the Vault-managed intermediate CA"
  value       = vault_mount.pki_int.path
}

output "kv_mount_path" {
  description = "KV v2 mount path for team secrets (enabled by Vault dev mode)"
  value       = "secret"
}
