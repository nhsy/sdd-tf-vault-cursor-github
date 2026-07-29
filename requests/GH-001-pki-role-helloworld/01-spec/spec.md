# Infrastructure Request Specification

| Field | Value |
|-------|-------|
| **GitHub Issue** | GH-001 |
| **Status** | Approved |
| **Author** | platform-team |
| **Date** | 2026-07-29 |

## Context

The `pki-role-helloworld` service needs a Vault PKI certificate issuance role on the local intermediate CA (`pki-int`) so it can obtain TLS certificates at runtime for `helloworld.example.com`. Environment: `local`. This request is PKI-only — no KV secret path scaffolding.

## Requirements

| # | Requirement | Source (Issue field) |
|---|-------------|----------------------|
| R1 | Service name: `pki-role-helloworld` | Service name |
| R2 | Team: `platform` | Team |
| R3 | Allowed domains: `helloworld.example.com` | Allowed domains |
| R4 | Allow subdomains: `false` | Allow subdomains |

## Non-goals

- Production Vault cluster changes (local environment only in v1)
- KV secret path scaffolding (PKI role only)
- Access to other teams' secret paths
- Issuing certificates outside `helloworld.example.com`

## Verification

How we will confirm this request is fulfilled:

- [x] Vault policy `platform-pki-role-helloworld` exists with PKI issue/sign on the service role
- [x] PKI role `platform-pki-role-helloworld` with `allowed_domains = ["helloworld.example.com"]`
- [x] `terraform plan` shows only expected resources (policy + PKI role)
- [x] Certificate issue succeeds for `helloworld.example.com` and fails for other CNs

## Sign-off

| Role | Name | Approved | Date |
|------|------|----------|------|
| Requester | platform-team | ☑ | 2026-07-29 |
| Platform lead | platform-lead | ☑ | 2026-07-29 |

**Spec approved. Proceed to implementation plan.**
