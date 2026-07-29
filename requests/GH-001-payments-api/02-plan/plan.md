# Implementation Plan

| Field | Value |
|-------|-------|
| **GitHub Issue** | GH-001 |
| **Spec reference** | `01-spec/spec.md` |
| **Status** | Approved |
| **Author** | platform-engineer |
| **Date** | 2026-07-29 |

## Summary

Onboard `payments-api` to Vault using the standard `vault-service-onboard` module. Creates a least-privilege policy (KV + PKI), a PKI role for `payments-api.example.com`, and scaffolds `config` and `db` secret paths.

## Module selection

| Component | Choice | Rationale |
|-----------|--------|-----------|
| Terraform module | `terraform/modules/vault-service-onboard` | Standard platform module for Vault service onboarding |

## Input mapping

Values copied verbatim from approved spec:

| Module variable | Value | Spec requirement |
|-----------------|-------|------------------|
| `service_name` | `payments-api` | R1 |
| `team` | `payments` | R2 |
| `allowed_domains` | `["payments-api.example.com"]` | R3 |
| `allow_subdomains` | `false` | R4 |
| `secret_paths` | `["config", "db"]` | R5 |
| `pki_mount_path` | `pki-int` | Platform default |
| `kv_mount_path` | `secret` | Platform default |

## Resources created

| Resource | Name | Purpose |
|----------|------|---------|
| `vault_policy` | `payments-payments-api` | Read/list on team KV paths + PKI issue/sign |
| `vault_pki_secret_backend_role` | `payments-payments-api` | Issue TLS certs for `payments-api.example.com` |
| `vault_kv_secret_v2` | `config`, `db` | Path scaffolding with lifecycle ignore on data |

## Risk assessment

| Risk | Mitigation |
|------|------------|
| Over-broad policy | Policy scoped to `teams/payments/payments-api/*` and PKI role only |
| Wrong PKI domains | Values from spec: `payments-api.example.com`, subdomains disallowed |

## Rollback

```bash
cd requests/GH-001-payments-api/03-terraform
terraform destroy
```

## Sign-off

| Role | Name | Approved | Date |
|------|------|----------|------|
| Platform engineer | platform-engineer | ☑ | 2026-07-29 |

**Plan approved. Proceed to Terraform implementation.**
