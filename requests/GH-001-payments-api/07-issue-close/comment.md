## Platform Engineering — Vault onboarding complete

**GitHub Issue:** GH-001
**PR:** (link)
**Validation:** PASS

### Summary

Vault service onboarding Terraform has been validated and reviewed. Pull request ready for merge.

### Resources created

- Policy: `payments-payments-api`
- PKI role: `payments-payments-api`
- Secret paths: `secret/teams/payments/payments-api/config`, `secret/teams/payments/payments-api/db`

### Next steps for requester

1. Review and merge the PR
2. Application team can read secrets from KV and issue TLS certificates via `pki-int/issue/payments-payments-api`
