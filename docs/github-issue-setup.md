# GitHub Issue Setup

Configure your GitHub repository for Platform Engineering infrastructure requests.

## Repository requirements

- GitHub Free or higher (no enterprise features required)
- GitHub Actions enabled
- Docker installed locally (default Vault dev mode and GitHub MCP)

## Create required labels

Run these `gh` CLI commands from the repository root:

```bash
gh label create "vault-request" \
  --color "0075ca" \
  --description "Vault service onboarding request"

gh label create "env:local" \
  --color "0e8a16" \
  --description "Local environment target"

gh label create "env:staging" \
  --color "e4e669" \
  --description "Staging environment target"

gh label create "env:prod" \
  --color "d93f0b" \
  --description "Production environment target"
```

The `vault-request` label is applied automatically by the Issue Form. The `env:*` labels can optionally be added by the platform lead during triage.

## Issue Form

The repository ships with `.github/ISSUE_TEMPLATE/vault-request.yml`. When a contributor opens a new issue and selects **Vault Service Onboarding Request**, they get a structured form with all required fields.

The form automatically applies the `vault-request` label.

## Example issue

**Title:** Onboard auth-api to Vault

**Filled form:**

| Field | Value |
|-------|-------|
| Service name | `auth-api` |
| Team | `identity` |
| Environment | `local` |
| Allowed domains | `auth-api.example.com` |
| Allow subdomains | `no` |
| Secret paths | `config, session-keys` |
| Acceptance criteria | Service can issue TLS certs for allowed domains and read config and session-keys |
| Platform lead approver | `platform-lead` |

This becomes `requests/GH-002-auth-api/` after the `github-issue-to-spec` skill runs (issue number zero-padded to three digits).

## Workflow statuses

| GitHub state | Maps to repo phase |
|-------------|-------------------|
| Issue open | Filed; pending spec |
| Comment: "Spec ready for review" | Phase 1 complete |
| Comment: "Plan approved" | Phase 2 complete |
| PR open | Phase 6 complete |
| Issue closed | Phase 7 complete; merged |

## GitHub MCP in Cursor

1. Create a Personal Access Token at https://github.com/settings/tokens
   - Scopes required: `repo`, `issues`
2. Set `GITHUB_PERSONAL_ACCESS_TOKEN` in your `.env`
3. Copy `.cursor/mcp.json.example` to `.cursor/mcp.json`
4. Open Cursor Settings → MCP
5. Verify the GitHub server shows as connected
6. Test: ask the agent to "list open issues labeled vault-request"

## GitHub Actions CI

The workflow at `.github/workflows/validate.yml` runs on every PR touching `terraform/`, `requests/`, `tests/`, `scripts/`, or `platform/`:

| Job | Checks |
|-----|--------|
| `lint` | `terraform fmt -check`, `tflint`, `shellcheck`, `gitleaks` |
| `terraform-validate` | `terraform validate` on every layer, module, example, and request |
| `test` | Starts Vault dev mode, applies the platform layer, runs Terratest against it |
| `phase-order` | Phase order gates for every request directory |

The `test` job runs against a real Vault rather than skipping, so the PKI
least-privilege assertions actually execute.

## Example issues for demos

| Issue # | Title | Purpose |
|---------|-------|---------|
| #1 | Onboard pki-role-helloworld to Vault | Golden example (in repo) |
| #2 | Onboard auth-api to Vault | Live demo issue |

Create Issue #2 for live demos so GH-001 remains the checked-in reference.
