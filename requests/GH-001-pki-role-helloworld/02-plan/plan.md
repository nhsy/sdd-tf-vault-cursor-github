# Implementation Plan

| Field | Value |
|-------|-------|
| **GitHub Issue** | GH-001 |
| **Spec reference** | `01-spec/spec.md` |
| **Status** | Approved |
| **Author** | platform-engineer |
| **Date** | 2026-07-29 |

## Summary

Create a Vault PKI role for `pki-role-helloworld` using the standard `vault-service-onboard` module. Creates a least-privilege policy (PKI issue/sign) and a PKI role for `helloworld.example.com`. No KV secret paths.

## Module selection

| Component | Choice | Rationale |
|-----------|--------|-----------|
| Terraform module | `terraform/modules/vault-service-onboard` | Standard platform module; `secret_paths = []` skips KV scaffolding |

## Input mapping

Values copied verbatim from approved spec:

| Module variable | Value | Spec requirement |
|-----------------|-------|------------------|
| `service_name` | `pki-role-helloworld` | R1 |
| `team` | `platform` | R2 |
| `allowed_domains` | `["helloworld.example.com"]` | R3 |
| `allow_subdomains` | `false` | R4 |
| `secret_paths` | `[]` | PKI-only (no KV) |
| `pki_mount_path` | `pki-int` | Platform default |
| `kv_mount_path` | `secret` | Platform default |

## Resources created

| Resource | Name | Purpose |
|----------|------|---------|
| `vault_policy` | `platform-pki-role-helloworld` | PKI issue/sign on the service role |
| `vault_pki_secret_backend_role` | `platform-pki-role-helloworld` | Issue TLS certs for `helloworld.example.com` |

## Risk assessment

| Risk | Mitigation |
|------|------------|
| Over-broad PKI role | Domains from spec only: `helloworld.example.com`, subdomains disallowed |
| Accidental KV scaffolding | `secret_paths = []` — no `vault_kv_secret_v2` resources |

## Rollback

```bash
cd requests/GH-001-pki-role-helloworld/03-terraform
terraform destroy
```

## Sign-off

| Role | Name | Approved | Date |
|------|------|----------|------|
| Platform engineer | platform-engineer | ☑ | 2026-07-29 |

**Plan approved. Proceed to Terraform implementation.**
