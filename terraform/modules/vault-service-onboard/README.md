# vault-service-onboard

Onboards a service to Vault with least-privilege access:

- **Vault ACL policy** scoped to `secret/teams/{team}/{service_name}/*` and PKI issue/sign on the service role
- **PKI role** on `pki-int` for TLS certificate issuance to approved domains
- **KV v2 path scaffolding** for each requested secret path (`secret_paths = []` skips scaffolding)

## Usage

```hcl
module "pki_role_helloworld" {
  source = "../../terraform/modules/vault-service-onboard"

  service_name       = "pki-role-helloworld"
  team               = "platform"
  secret_paths       = []
  allowed_domains    = ["helloworld.example.com"]
  allow_bare_domains = true
  allow_subdomains   = false
  pki_mount_path     = "pki-int"
  kv_mount_path      = "secret"
}
```

## Inputs

| Name | Description | Required |
|------|-------------|----------|
| `service_name` | Service identifier | yes |
| `team` | Owning team | yes |
| `secret_paths` | Path suffixes to scaffold (empty list = PKI-only) | yes |
| `allowed_domains` | Domains the PKI role may issue for | yes |
| `allow_bare_domains` | Allow bare domains | no (default: `true`) |
| `allow_subdomains` | Allow subdomains | no (default: `false`) |
| `pki_mount_path` | Intermediate PKI mount | no (default: `pki-int`) |
| `kv_mount_path` | KV v2 mount | no (default: `secret`) |

## Policy example

For `team=platform`, `service_name=pki-role-helloworld`:

```hcl
path "secret/data/teams/platform/pki-role-helloworld/*" {
  capabilities = ["read", "list"]
}

path "secret/metadata/teams/platform/pki-role-helloworld/*" {
  capabilities = ["read", "list"]
}

path "pki-int/issue/platform-pki-role-helloworld" {
  capabilities = ["create", "update"]
}

path "pki-int/sign/platform-pki-role-helloworld" {
  capabilities = ["create", "update"]
}
```

## Notes

- Scaffold secrets contain `_managed_by` and `_scaffold` markers; real secret values are injected separately.
- `lifecycle.ignore_changes` on `data_json` prevents Terraform from overwriting application-managed secret data.
- PKI roles are created on the platform intermediate CA (`pki-int`).
