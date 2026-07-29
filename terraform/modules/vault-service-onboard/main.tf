locals {
  policy_name = "${var.team}-${var.service_name}"
  role_name   = "${var.team}-${var.service_name}"

  # KV v2 data paths for read/list access
  secret_base = "${var.kv_mount_path}/data/teams/${var.team}/${var.service_name}"
  secret_meta = "${var.kv_mount_path}/metadata/teams/${var.team}/${var.service_name}"

  # PKI-only requests pass secret_paths = [], so the KV stanzas are omitted
  # rather than pre-authorising paths the request never asked for.
  kv_policy = length(var.secret_paths) == 0 ? "" : <<-EOT
    path "${local.secret_base}/*" {
      capabilities = ["read", "list"]
    }

    path "${local.secret_meta}/*" {
      capabilities = ["read", "list"]
    }

    path "${local.secret_meta}/" {
      capabilities = ["list"]
    }
  EOT

  pki_policy = <<-EOT
    path "${var.pki_mount_path}/issue/${local.role_name}" {
      capabilities = ["create", "update"]
    }

    path "${var.pki_mount_path}/sign/${local.role_name}" {
      capabilities = ["create", "update"]
    }
  EOT

  policy_document = join("\n\n", compact([trimspace(local.kv_policy), trimspace(local.pki_policy)]))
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

  allow_localhost             = var.allow_localhost
  allow_ip_sans               = var.allow_ip_sans
  allow_wildcard_certificates = var.allow_wildcard_certificates
  server_flag                 = var.server_flag
  client_flag                 = var.client_flag

  ttl            = var.cert_ttl
  max_ttl        = var.cert_max_ttl
  key_type       = var.key_type
  key_bits       = var.key_bits
  generate_lease = var.generate_lease
  no_store       = var.no_store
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
