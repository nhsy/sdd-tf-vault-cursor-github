# pki-role

Creates a Vault PKI secret backend role for TLS certificate issuance.

Pattern adapted from [terraform-vault-gha-cicd](https://github.com/nhsy-hcp/terraform-vault-gha-cicd) `modules/pki-role`.

## Usage

```hcl
module "server" {
  source = "../../terraform/modules/pki-role"

  backend            = "pki-int"
  name               = "platform-pki-role-helloworld"
  allowed_domains    = ["helloworld.example.com"]
  allow_bare_domains = true
  allow_subdomains   = false
}
```

## Least privilege by default

Vault defaults several name-matching flags to `true`, which would let a role issue
certificates outside `allowed_domains`. This module sets every one of them
explicitly and defaults them to the restrictive value:

| Input | Module default | Vault default | Effect when true |
|-------|----------------|---------------|------------------|
| `allow_localhost` | `false` | `true` | certificates for `localhost`/`localdomain` |
| `allow_ip_sans` | `false` | `true` | requester-supplied IP SANs |
| `allow_wildcard_certificates` | `false` | `true` | wildcard common names |
| `client_flag` | `false` | `true` | certificates usable for client auth |
| `allow_any_name` | `false` | `false` | any common name, ignoring `allowed_domains` |
| `allow_glob_domains` | `false` | `false` | glob patterns in `allowed_domains` |
| `enforce_hostnames` | `true` | `true` | (restrictive when true) |
| `server_flag` | `true` | `true` | certificates usable for server auth |

Widen a flag only when the approved request asks for it.

## Other inputs

| Name | Description | Default |
|------|-------------|---------|
| `backend` | PKI mount path (required) | — |
| `name` | PKI role name (required) | — |
| `allowed_domains` | Domains the role may issue for | `[]` |
| `allow_bare_domains` | Allow the bare domains | `false` |
| `allow_subdomains` | Allow subdomains | `false` |
| `issuer_ref` | Named issuer reference | `default` |
| `ttl` / `max_ttl` | Certificate TTLs | `24h` / `168h` |
| `key_type` / `key_bits` | Key algorithm and size | `ec` / `256` |
| `generate_lease` | Generate a Vault lease per certificate | `false` |
| `no_store` | Skip storing issued certificates | `false` |

`key_type` and `key_bits` are validated individually, and a resource precondition
rejects invalid pairings (for example `rsa` with `256` bits).
