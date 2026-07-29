# vault-service-onboard

Onboards a service to Vault with least-privilege access:

- **Vault ACL policy** scoped to `secret/teams/{team}/{service_name}/*` and PKI issue/sign on the service role
- **PKI role** on `pki-int` for TLS certificate issuance to approved domains
- **KV v2 path scaffolding** for each requested secret path

Passing `secret_paths = []` makes the request PKI-only: no KV paths are scaffolded
**and** the KV stanzas are omitted from the policy, so nothing is pre-authorised.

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
| `allow_localhost` | Allow `localhost` certificates (Vault defaults to `true`) | no (default: `false`) |
| `allow_ip_sans` | Allow requester-supplied IP SANs (Vault defaults to `true`) | no (default: `false`) |
| `allow_wildcard_certificates` | Allow wildcard certificates (Vault defaults to `true`) | no (default: `false`) |
| `server_flag` | Certificates valid for server auth | no (default: `true`) |
| `client_flag` | Certificates valid for client auth (Vault defaults to `true`) | no (default: `false`) |
| `cert_ttl` / `cert_max_ttl` | Certificate TTLs | no (default: `24h` / `168h`) |
| `key_type` / `key_bits` | Key algorithm and size | no (default: `ec` / `256`) |
| `generate_lease` | Generate a Vault lease per certificate | no (default: `false`) |
| `no_store` | Skip storing issued certificates | no (default: `false`) |
| `pki_mount_path` | Intermediate PKI mount | no (default: `pki-int`) |
| `kv_mount_path` | KV v2 mount | no (default: `secret`) |

See [`pki-role`](../pki-role/README.md) for why the certificate-scope flags default
to the restrictive value rather than Vault's default.

## Policy example

For `team=platform`, `service_name=pki-role-helloworld` with `secret_paths = ["config"]`:

```hcl
path "secret/data/teams/platform/pki-role-helloworld/*" {
  capabilities = ["read", "list"]
}

path "secret/metadata/teams/platform/pki-role-helloworld/*" {
  capabilities = ["read", "list"]
}

path "secret/metadata/teams/platform/pki-role-helloworld/" {
  capabilities = ["list"]
}

path "pki-int/issue/platform-pki-role-helloworld" {
  capabilities = ["create", "update"]
}

path "pki-int/sign/platform-pki-role-helloworld" {
  capabilities = ["create", "update"]
}
```

With `secret_paths = []` only the two `pki-int/` stanzas are generated.

## Notes

- Scaffold secrets contain `_managed_by` and `_scaffold` markers; real secret values are injected separately.
- `lifecycle.ignore_changes` on `data_json` prevents Terraform from overwriting application-managed secret data.
- PKI roles are created on the platform intermediate CA (`pki-int`).
