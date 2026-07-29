output "policy_name" {
  description = "Name of the Vault ACL policy"
  value       = vault_policy.service.name
}

output "pki_role_name" {
  description = "Name of the PKI secret backend role"
  value       = module.pki_role.name
}

output "secret_paths" {
  description = "Full KV v2 paths for onboarded secrets"
  value       = [for p in var.secret_paths : "${var.kv_mount_path}/teams/${var.team}/${var.service_name}/${p}"]
}

output "pki_mount_path" {
  description = "PKI intermediate mount path used for certificate issuance"
  value       = var.pki_mount_path
}
