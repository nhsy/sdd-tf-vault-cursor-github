# Demo Walkthrough (~15 minutes)

End-to-end demonstration of the Platform Engineering Copilot workflow.

## Before you start

```bash
cp .env.example .env
task init              # chmod scripts, install pre-commit hooks
task up                # Vault dev server + platform Terraform
cp .cursor/mcp.json.example .cursor/mcp.json
# Authenticate GitHub MCP in Cursor (Settings → MCP)
```

`task up` starts Vault in dev mode (Docker by default) and applies platform Terraform. For CLI-only hosts, use `VAULT_DEV_MODE=cli task up`. See [setup.md](setup.md) for details.

Golden example (pre-built): `requests/GH-001-payments-api/`

Live demo issue: create **Issue #2** in GitHub (see [github-issue-setup.md](github-issue-setup.md))

---

## Phase 1 — GitHub Issue to Spec (2 min)

**Prompt:**

> Use the github-issue-to-spec skill to read GitHub Issue #2 and create the specification.

**Show:** `requests/GH-2-*/01-spec/spec.md` — requirements mapped to Issue fields, sign-off table.

**Say:** "Spec is independently reviewable. Platform lead approves before any Terraform exists."

**Action:** Mark sign-off ☑ and say "approved".

---

## Phase 2 — Spec to Plan (2 min)

**Prompt:**

> Use the spec-to-plan skill for GH-2.

**Show:** Input mapping table — values copied verbatim from spec.

**Say:** "Plan tells engineers exactly which module and variables. No invention."

**Action:** Approve plan.

---

## Phase 3 — Plan to Terraform (2 min)

**Prompt:**

> Use the plan-to-terraform skill for GH-2.

**Show:** Thin `main.tf` calling `vault-service-onboard` module (KV paths + PKI role).

**Say:** "Request layer is a wrapper. Platform module is the reusable product."

---

## Phase 4 — Validation (2 min)

**Prompt:**

> Use the validate-infra skill for GH-2.

```bash
task validate REQUEST=GH-2-<service>
```

Requires Vault running (`task up`). The validate script calls `ensure-vault-ready.sh` to restart the dev server if needed.

**Show:** `04-validation/report.md` with PASS verdict and plan summary.

**Say:** "Evidence artifact for auditors — plan output committed, not ephemeral."

---

## Phase 5 — Bugbot Review (2 min)

**Prompt:**

> Use the bugbot-review skill for GH-2.

**Show:** `05-review/bugbot.md` with findings table.

**Say:** "Mandatory automated review gate before PR. Critical findings block merge."

---

## Phase 6 — GitHub PR (2 min)

**Prompt:**

> Use the open-github-pr skill for GH-2.

**Show:** PR with links to spec/plan/validation artifacts. `06-pr/metadata.json`. PR body links to the GitHub Issue; the issue is closed manually in phase 7 (not via `Closes #`).

**Say:** "PR description points reviewers to the right phase for their concern."

---

## Phase 7 — Close GitHub Issue (1 min)

**Prompt:**

> Use the github-issue-update skill for GH-2.

**Show:** GitHub Issue comment with PR link. `07-issue-close/comment.md`.

**Say:** "Traceability loop closed — Issue updated with evidence and closed."

---

## Key takeaways

1. **Traceability** — GH-2 threads through every directory
2. **Separation** — spec reviewer never sees Terraform
3. **Determinism** — skills are procedures with gates, not autonomous agents
4. **Evidence** — validation report + Bugbot findings are committed
5. **Local parity** — same modules run on Vault dev and target real clusters via environment tfvars

## Quick path (golden example only)

If short on time, walk through the pre-built example (requires `task up` first):

```bash
task validate REQUEST=GH-001-payments-api
cat requests/GH-001-payments-api/01-spec/spec.md
cat requests/GH-001-payments-api/03-terraform/main.tf
cat requests/GH-001-payments-api/04-validation/report.md
```
