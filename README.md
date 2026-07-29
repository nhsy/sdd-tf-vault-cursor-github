# Platform Engineering Copilot (GitHub Issues variant)

An open-source reference implementation showing how **Cursor** improves software delivery in regulated platform engineering teams.

This repository demonstrates a **specification-driven workflow** that converts approved GitHub Issues into production-ready Terraform — with every phase independently reviewable.

## Workflow

```
GitHub Issue → Specification → Implementation Plan → Terraform → Validation → Review → GitHub PR → Issue Close
```

Each phase lives in its own directory under `requests/GH-<issue-number>-<service>/`, so reviewers can approve specs without reading Terraform, and platform engineers can audit validation evidence without leaving GitHub.

## What this delivers

For each approved **Vault service onboarding** request, the copilot produces:

- **KV v2 secret paths** under `secret/teams/<team>/<service>/`
- **Least-privilege Vault ACL policy** scoped to those paths
- **Kubernetes auth role** bound to a Kubernetes service account

## Stack (all OSS, runs locally)

| Component | Purpose |
|-----------|---------|
| [Vault OSS](https://www.vaultproject.io/) | Secrets management (dev mode via Docker or CLI) |
| [Docker](https://www.docker.com/) | Vault dev container (default runtime) |
| [Terraform OSS](https://www.terraform.io/) | Infrastructure as code |
| [GitHub Issues](https://github.com/) | Infrastructure request intake |
| [GitHub Free](https://github.com/) | Pull request delivery |
| [Cursor](https://cursor.com/) | Rules, Skills, MCP, Bugbot |

No cloud resources are provisioned. No enterprise licences required.

## Quick start

### Prerequisites

- Docker (default) or [Vault CLI](https://developer.hashicorp.com/vault/install) (`VAULT_DEV_MODE=cli`)
- Terraform ≥ 1.5, Go ≥ 1.21, Task ≥ 3.x
- Optional: [tflint](https://github.com/terraform-linters/tflint)

### Bootstrap local platform

```bash
cp .env.example .env
task init             # chmod scripts, install pre-commit hooks
task up               # Vault dev server + Terraform platform
task test:local       # Terratest against local Vault
```

`task up` starts Vault in dev mode (Docker container by default), then applies platform Terraform to enable the Kubernetes auth backend.

CLI mode alternative (no Docker required):

```bash
VAULT_DEV_MODE=cli task up
```

Bootstrap writes runtime state under `.tmp/` (gitignored):

| File | Purpose |
|------|---------|
| `.tmp/platform-state` | Mode, address, token, container name or CLI process PID |
| `.tmp/vault-dev.log` | Vault dev server log (CLI mode only) |

Stop the dev server or remove temp files:

```bash
task down             # stop Vault container or CLI process
task clean            # remove .tmp/ and Terraform cache
```

### Run validation on the golden example

```bash
task validate REQUEST=GH-001-payments-api
```

See [docs/setup.md](docs/setup.md) for full setup including MCP configuration.

### Common tasks

| Task | Description |
|------|-------------|
| `task deps` | Check required tools are installed |
| `task up` | Start Vault dev server and apply platform Terraform |
| `task down` | Stop Vault dev server |
| `task clean` | Remove `.tmp/` and Terraform cache |
| `task lint` | Format, shellcheck, and gitleaks |
| `task test:local` | Terratest against local Vault |
| `task validate REQUEST=<id>` | fmt, validate, and plan for a request |
| `task check-phase REQUEST=<id>` | Verify phase order gates |

## Repository layout

```
requests/          One folder per GitHub Issue; phases are numbered subdirs
terraform/         Platform bootstrap + reusable vault-service-onboard module
platform/          Bootstrap and teardown scripts for Vault dev mode
.tmp/              Runtime state and logs (created by bootstrap; gitignored)
.cursor/           Rules and Skills that encode the workflow gates
.github/           CI workflow + Issue Form template (ISSUE_TEMPLATE/)
docs/              Setup guide, demo script, architecture notes
tests/             Terratest integration tests
```

## Request naming

| GitHub Issue | Request directory |
|-------------|------------------|
| Issue #1 for payments-api | `requests/GH-001-payments-api/` |
| Issue #42 for auth-api | `requests/GH-42-auth-api/` |

## Cursor integrations

| Integration | Role |
|-------------|------|
| **Cursor Rules** | Enforce phase order, spec format, Terraform conventions |
| **Cursor Skills** | Deterministic procedures for each workflow step |
| **GitHub MCP** | Read issues, create branches and pull requests, close issues |
| **Bugbot** | Mandatory code review subagent before PR merge |

Skills are **explicitly invoked** — the agent does not autonomously skip gates.

## What this teaches (interview talking points)

1. **Traceability** — GitHub Issue number threads through every artifact directory
2. **Separation of concerns** — Spec, plan, code, validation, and review are distinct review surfaces
3. **Determinism over autonomy** — Skills are procedures with human approval gates, not open-ended agents
4. **Least privilege** — Vault policies are generated from Issue fields and reviewed before implementation
5. **Evidence for auditors** — Validation reports and Bugbot findings are committed artifacts
6. **Local parity** — Same Terraform modules run on Vault dev and would target real clusters via environment tfvars

## Demo

Follow [docs/demo-walkthrough.md](docs/demo-walkthrough.md) for a ~15 minute end-to-end walkthrough using the golden example at `requests/GH-001-payments-api/`.

## Licence

MIT
