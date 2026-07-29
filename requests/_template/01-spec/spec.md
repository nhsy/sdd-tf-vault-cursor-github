# Infrastructure Request Specification

| Field | Value |
|-------|-------|
| **GitHub Issue** | GH-XXX |
| **Status** | Draft |
| **Author** | |
| **Date** | |

## Context

<!-- Why is this request needed? Include Environment from the GitHub Issue (local, staging, prod). -->

## Requirements

| # | Requirement | Source (Issue field) |
|---|-------------|----------------------|
| R1 | | Service name |
| R2 | | Team |
| R3 | | Allowed domains |
| R4 | | Allow subdomains |
| R5 | | Secret paths |

## Non-goals

- Production Vault cluster changes (local environment only in v1)
- Application secret value injection (paths only)
- Cross-team secret access
- Issuing certificates outside approved domains

## Verification

How we will confirm this request is fulfilled. Merge acceptance criteria from the GitHub Issue with the standard technical checks below:

<!-- Copy ### Acceptance criteria from the issue, then ensure these technical checks are included: -->

- [ ] Vault policy `{team}-{service_name}` exists with read/list on team paths and PKI issue/sign on the service role
- [ ] PKI role `{team}-{service_name}` with `allowed_domains` from the issue
- [ ] KV paths scaffolded: `secret/teams/{team}/{service_name}/{path}` for each requested path
- [ ] `terraform plan` shows only expected resources
- [ ] Terratest or manual Vault CLI confirms policy content

## Sign-off

| Role | Name | Approved | Date |
|------|------|----------|------|
| Requester | | ☐ | |
| Platform lead | <!-- from issue: Platform lead approver --> | ☐ | |

**Do not proceed to implementation plan until Platform lead approval is recorded.**
