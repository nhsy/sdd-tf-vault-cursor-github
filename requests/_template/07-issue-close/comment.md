## Platform Engineering — Vault onboarding complete

**GitHub Issue:** GH-XXX
**PR:** (link)
**Validation:** PASS

### Summary

Vault service onboarding Terraform has been validated and reviewed. Pull request ready for merge.

### Resources created

- Policy: `{team}-{service_name}`
- PKI role: `{team}-{service_name}`
- Secret paths: (list)

### Next steps for requester

1. Review and merge the PR
2. Application team can read secrets from KV and issue TLS certificates via `pki-int/issue/{role}`
