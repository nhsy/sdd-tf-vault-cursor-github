# Demo Walkthrough (~15 minutes)

End-to-end demo: GitHub Issue → Vault **PKI role** on `pki-int` (allowed domains become a certificate issuance role).

## Before you start

```bash
cp .env.example .env
task init              # chmod scripts, install pre-commit hooks
task up                # Vault dev server + platform Terraform (mounts pki + pki-int)
cp .cursor/mcp.json.example .cursor/mcp.json
# Authenticate GitHub MCP in Cursor (Settings → MCP)
```

`task up` starts Vault in dev mode (Docker by default) and applies platform Terraform, which mounts a Vault-managed root CA (`pki`) and intermediate CA (`pki-int`). Request modules create PKI roles on `pki-int`. For CLI-only hosts, use `VAULT_DEV_MODE=cli task up`. See [setup.md](setup.md) for details.

Golden example (pre-built): `requests/GH-001-pki-role-helloworld/` — role `platform-pki-role-helloworld` for `helloworld.example.com`

Live demo issue: create **Issue #2** in GitHub (see [github-issue-setup.md](github-issue-setup.md))

---

## Phase 1 — GitHub Issue to Spec (2 min)

**Prompt:**

> Use the github-issue-to-spec skill to read GitHub Issue #2 and create the specification.

**Show:** `requests/GH-002-*/01-spec/spec.md` — R3/R4 (`allowed_domains`, `allow_subdomains`) and verification for PKI role `{team}-{service}`.

**Say:** "Allowed domains are requirements, not suggestions — they become the PKI role."

**Action:** Mark sign-off ☑ and say "approved".

---

## Phase 2 — Spec to Plan (2 min)

**Prompt:**

> Use the spec-to-plan skill for GH-002.

**Show:** Input mapping for `allowed_domains` / `pki_mount_path` and resource `vault_pki_secret_backend_role`.

**Say:** "Plan names the module and copies domains verbatim. No invention."

**Action:** Approve plan.

---

## Phase 3 — Plan to Terraform (2 min)

**Prompt:**

> Use the plan-to-terraform skill for GH-002.

**Show:** Thin `main.tf` calling `vault-service-onboard` with `allowed_domains`, `allow_bare_domains`, `pki_mount_path = "pki-int"`. Role name = `{team}-{service_name}`.

**Say:** "Request layer is a wrapper. The platform module owns the PKI role product."

---

## Phase 4 — Validation (2 min)

**Prompt:**

> Use the validate-infra skill for GH-002.

```bash
task validate REQUEST=GH-002-<service>
```

Requires Vault running (`task up`). The validate script calls `ensure-vault-ready.sh` to restart the dev server if needed.

**Show:** `04-validation/report.md` with PASS verdict and plan summary including `pki_role_name`.

**Say:** "Evidence artifact for auditors — planned PKI role name is committed, not ephemeral."

---

## Phase 5 — Bugbot Review (2 min)

**Prompt:**

> Use the bugbot-review skill for GH-002.

**Show:** `05-review/bugbot.md` — look for over-broad domains or policy issue/sign scope.

**Say:** "Mandatory automated review gate before PR. Critical findings block merge."

---

## Phase 6 — GitHub PR (2 min)

**Prompt:**

> Use the open-github-pr skill for GH-002.

**Show:** PR with links to spec/plan/validation artifacts. `06-pr/metadata.json`. PR body links to the GitHub Issue; the issue is closed manually in phase 7 (not via `Closes #`).

**Say:** "Reviewers can jump to the spec for domains and the validation report for `pki_role_name`."

---

## Phase 7 — Close GitHub Issue (1 min)

**Prompt:**

> Use the github-issue-update skill for GH-002.

**Show:** GitHub Issue comment with PR link and issue path `pki-int/issue/{role}`. `07-issue-close/comment.md`.

**Say:** "Traceability loop closed — Issue updated with the PKI role evidence and closed."

---

## Prove the PKI role (optional, ~1 min)

After `task up`, apply the golden example and issue a certificate:

```bash
# Credentials come from the bootstrap state file; the request provider block
# reads TF_VAR_vault_token, so exporting VAULT_TOKEN alone is not enough.
set -a && . .tmp/platform-state && set +a
export TF_VAR_vault_addr="$VAULT_ADDR" TF_VAR_vault_token="$VAULT_TOKEN"

cd requests/GH-001-pki-role-helloworld/03-terraform
terraform apply -auto-approve

vault read pki-int/roles/platform-pki-role-helloworld
vault write pki-int/issue/platform-pki-role-helloworld \
  common_name=helloworld.example.com ttl=1h
```

These all fail, which is the point — the role is narrower than Vault's defaults:

```bash
vault write pki-int/issue/platform-pki-role-helloworld common_name=evil.example.com
vault write pki-int/issue/platform-pki-role-helloworld common_name=localhost
vault write pki-int/issue/platform-pki-role-helloworld common_name='*.helloworld.example.com'
```

Vault defaults `allow_localhost`, `allow_ip_sans` and `allow_wildcard_certificates`
to `true`; the `pki-role` module pins them to `false` so the issued scope matches
the approved spec. `tests/vault_service_onboard_test.go` asserts each rejection.

See also [terraform/modules/pki-role/README.md](../terraform/modules/pki-role/README.md).

---

## Key takeaways

1. **Domains → role** — Issue `allowed_domains` become `vault_pki_secret_backend_role` with no invention
2. **Naming** — policy and PKI role are `{team}-{service_name}` (golden: `platform-pki-role-helloworld`)
3. **Traceability** — GH-002 threads through every directory
4. **Evidence** — validation report records `pki_role_name`; Bugbot findings are committed
5. **Prove it** — `pki-int/issue/{role}` issues TLS for approved CNs only

## Quick path (golden example only)

If short on time, walk through the pre-built PKI example (requires `task up` first):

```bash
task validate REQUEST=GH-001-pki-role-helloworld
cat requests/GH-001-pki-role-helloworld/01-spec/spec.md
cat requests/GH-001-pki-role-helloworld/03-terraform/main.tf
cat requests/GH-001-pki-role-helloworld/04-validation/report.md
# optional: apply + issue (see Prove the PKI role above)
```
