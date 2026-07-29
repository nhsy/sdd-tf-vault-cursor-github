---
name: github-issue-update
description: Post a completion comment to the GitHub Issue via GitHub MCP and close it. Use after GitHub PR is created.
disable-model-invocation: true
---

# GitHub Issue Update

Post a completion comment to the GitHub Issue and close it. Save draft to `07-issue-close/comment.md`.

## Prerequisites

- PR created with metadata in `06-pr/metadata.json`
- GitHub MCP authenticated

## Steps

1. **Read** `06-pr/metadata.json` for PR URL and issue number
2. **Read** `04-validation/report.md` for verdict summary and plan output — extract `policy_name`, `pki_role_name`, and `secret_paths` from the plan summary section (these are the concrete values resolved at plan time, e.g. `platform-pki-role-helloworld`)
4. **Write** `requests/<id>/07-issue-close/comment.md` using the template from `requests/_template/07-issue-close/comment.md`
5. **Post comment** to the GitHub Issue via GitHub MCP (`add_issue_comment`)
6. **Ask user** whether to close the issue now or wait for PR merge
7. If confirmed: **close the issue** via GitHub MCP (`update_issue` with `state: closed`)

## Comment must include

- PR link
- Validation verdict
- Policy and role names created
- Secret paths scaffolded

## Output

```
requests/<id>/07-issue-close/comment.md
```

Comment posted on GitHub Issue #<number> and issue closed.
