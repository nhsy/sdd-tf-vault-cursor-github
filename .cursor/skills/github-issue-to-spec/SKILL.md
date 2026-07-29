---
name: github-issue-to-spec
description: Read an approved GitHub infrastructure request via GitHub MCP and write a specification to requests/GH-<issue-number>-<service>/01-spec/spec.md. Use when starting a new workflow from a GitHub Issue or when the user asks to create a spec from an issue.
disable-model-invocation: true
---

# GitHub Issue to Spec

Convert a GitHub infrastructure request issue into `requests/GH-<issue-number>-<service>/01-spec/spec.md`.

## Prerequisites

- GitHub MCP authenticated in Cursor
- GitHub Issue with label `vault-request` and all required fields (see `github-issue-schema` rule)

## Steps

1. **Read the GitHub Issue** via GitHub MCP using the issue number (e.g. `get_issue` with issue number 42)
2. **Validate required fields** — reject if any field in `github-issue-schema` is missing; ask requester to complete the issue form before writing spec
3. **Parse fields** from the structured issue body (each section is prefixed `### Field name`):
   - Service name → R1
   - Team → R2
   - Kubernetes namespace → R3
   - Kubernetes service account → R4
   - Secret paths → R5
   - Environment → Context and Non-goals
   - Acceptance criteria → Verification checklist (requester items)
   - Platform lead approver → Sign-off table, Platform lead row
4. **Create request directory**: `requests/GH-<issue-number>-<service-name>/`
5. **Copy template** from `requests/_template/01-spec/spec.md`
6. **Fill all sections** (see `spec-format` rule):
   - Header: `GitHub Issue` = `GH-<issue-number>`, status = `Draft`, author from issue author
   - Context: include environment and service purpose
   - Requirements: R1–R5 from parsed fields
   - Non-goals: include environment-appropriate boundaries
   - Verification: merge issue acceptance criteria with standard technical checks from `spec-format` rule
   - Sign-off: requester from issue author; platform lead from `Platform lead approver` field
7. **Stop** — ask user to review spec and obtain platform lead sign-off before proceeding

## Output

```
requests/GH-<issue-number>-<service>/01-spec/spec.md
```

Do not create plan or Terraform until spec is approved.
