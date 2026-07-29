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
2. **Validate required fields** — reject if service name, team, namespace, service account, or secret paths are missing from the issue body; ask requester to update before writing spec
3. **Parse fields** from the structured issue body (each section is prefixed `### Field name`):
   - Service name → R1
   - Team → R2
   - Kubernetes namespace → R3
   - Kubernetes service account → R4
   - Secret paths → R5
   - Acceptance criteria → Verification checklist
4. **Create request directory**: `requests/GH-<issue-number>-<service-name>/`
5. **Copy template** from `requests/_template/01-spec/spec.md`
6. **Fill all sections**:
   - Header: set `GitHub Issue` to `GH-<issue-number>`, status to `Draft`, author from issue author
   - Map parsed fields to requirements R1–R5
   - Write context from issue description
   - Copy acceptance criteria to verification checklist
7. **Stop** — ask user to review spec and obtain platform lead sign-off before proceeding

## Output

```
requests/GH-<issue-number>-<service>/01-spec/spec.md
```

Do not create plan or Terraform until spec is approved.
