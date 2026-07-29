locals {
  policy_name = "${var.team}-${var.service_name}"
  role_name   = "${var.team}-${var.service_name}"

  # KV v2 data paths for read/list access
  secret_base = "${var.kv_mount_path}/data/teams/${var.team}/${var.service_name}"
  secret_meta = "${var.kv_mount_path}/metadata/teams/${var.team}/${var.service_name}"

  policy_document = <<-EOT
path "${local.secret_base}/*" {
  capabilities = ["read", "list"]
}

path "${local.secret_meta}/*" {
  capabilities = ["read", "list"]
}

path "${local.secret_meta}/" {
  capabilities = ["list"]
}

path "${var.pki_mount_path}/issue/${local.role_name}" {
  capabilities = ["create", "update"]
}

path "${var.pki_mount_path}/sign/${local.role_name}" {
  capabilities = ["create", "update"]
}
EOT
}

resource "vault_policy" "service" {
  name   = local.policy_name
  policy = local.policy_document
}

module "pki_role" {
  source = "../pki-role"

  backend            = var.pki_mount_path
  name               = local.role_name
  allowed_domains    = var.allowed_domains
  allow_bare_domains = var.allow_bare_domains
  allow_subdomains   = var.allow_subdomains
  ttl                = var.cert_ttl
  max_ttl            = var.cert_max_ttl
  key_type           = var.key_type
  key_bits           = var.key_bits
}

# Scaffold empty secrets so paths exist and appear in plan output.
resource "vault_kv_secret_v2" "paths" {
  for_each = toset(var.secret_paths)

  mount = var.kv_mount_path
  name  = "teams/${var.team}/${var.service_name}/${each.value}"

  data_json = jsonencode({
    _managed_by = "platform-copilot"
    _scaffold   = true
  })

  lifecycle {
    ignore_changes = [data_json]
  }
}
