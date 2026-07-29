## Platform Engineering — Vault PKI role complete

**GitHub Issue:** GH-001
**PR:** (link)
**Validation:** PASS

### Summary

Vault PKI role Terraform has been validated and reviewed. Pull request ready for merge.

### Resources created

- Policy: `platform-pki-role-helloworld`
- PKI role: `platform-pki-role-helloworld` (`allowed_domains = ["helloworld.example.com"]`)

### Next steps for requester

1. Review and merge the PR
2. Application team can issue TLS certificates via `pki-int/issue/platform-pki-role-helloworld` for `helloworld.example.com`
