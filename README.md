# Platform Engineering Copilot (GitHub Issues variant)

An open-source reference implementation showing how **Cursor** improves software delivery in regulated platform engineering teams.

This repository demonstrates a **specification-driven workflow** that converts approved GitHub Issues into production-ready Terraform — with every phase independently reviewable.

## Workflow

```
GitHub Issue → Specification → Implementation Plan → Terraform → Validation → Review → GitHub PR → Issue Close
```

Each phase lives in its own directory under `requests/GH-<NNN>-<service>/` (issue number zero-padded to three digits), so reviewers can approve specs without reading Terraform, and platform engineers can audit validation evidence without leaving GitHub.

## What this delivers

For each approved **Vault service onboarding** request, the copilot produces:

- **KV v2 secret paths** under `secret/teams/<team>/<service>/`
- **Least-privilege Vault ACL policy** scoped to those paths and PKI issue/sign
- **PKI role** on `pki-int` for TLS certificate issuance to approved domains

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
- Terraform ≥ 1.5, Go ≥ 1.21, Task ≥ 3.x, `curl`, `jq`
- Optional: [tflint](https://github.com/terraform-linters/tflint)

Copy and edit environment defaults:

```bash
cp .env.example .env
```

| Variable | Default | Purpose |
|----------|---------|---------|
| `VAULT_DEV_MODE` | `docker` | `docker` or `cli` |
| `VAULT_DEV_ROOT_TOKEN_ID` | `root` | Dev root token (Docker env and CLI `-dev-root-token-id`) |
| `VAULT_TOKEN` | `root` | Token for Terraform/API clients; must match `VAULT_DEV_ROOT_TOKEN_ID` |
| `VAULT_CONTAINER_NAME` | `vault-dev` | Docker container name |

### Bootstrap local platform

```bash
task init             # chmod scripts, install pre-commit hooks
task up               # Vault dev server + Terraform platform
task test:local       # Terratest against local Vault
```

`task up` starts Vault in dev mode (Docker container by default), then applies platform Terraform which mounts `pki` (Vault-managed root CA) and `pki-int` (intermediate CA signed by the root). Request modules create policies, KV paths, and PKI roles on `pki-int`.

CLI mode alternative (no Docker required):

```bash
VAULT_DEV_MODE=cli task up
```

Bootstrap writes runtime state under `.tmp/` (gitignored):

| File | Purpose |
|------|---------|
| `.tmp/platform-state` | Mode, address, root token ID, container name or CLI process PID |
| `.tmp/vault-dev.log` | Vault dev server log (CLI mode only) |

Stop the dev server and remove runtime files:

```bash
task down             # stop Vault and remove .tmp/
task clean            # remove .tmp/ and Terraform cache
```

### Run validation on the golden example

```bash
task validate REQUEST=GH-001-pki-role-helloworld
```

See [docs/setup.md](docs/setup.md) for full setup including MCP configuration, and [docs/architecture.md](docs/architecture.md) for the phase model and infrastructure layers.

### Common tasks

| Task | Description |
|------|-------------|
| `task deps` | Check required tools are installed |
| `task up` | Start Vault dev server and apply platform Terraform |
| `task down` | Stop Vault dev server and remove `.tmp/` |
| `task clean` | Remove `.tmp/` and Terraform cache |
| `task fmt` | Apply `terraform fmt` fixes |
| `task lint` | Strict fmt check, tflint, shellcheck, and gitleaks |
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
| Issue #1 for pki-role-helloworld | `requests/GH-001-pki-role-helloworld/` |
| Issue #2 for auth-api | `requests/GH-002-auth-api/` |

## Cursor integrations

| Integration | Role |
|-------------|------|
| **Cursor Rules** | Enforce phase order, spec format, Terraform conventions |
| **Cursor Skills** | Deterministic procedures for each workflow step |
| **GitHub MCP** | Read issues, create branches and pull requests, close issues in phase 7 |
| **Bugbot** | Mandatory code review subagent before PR merge |

Skills are **explicitly invoked** — the agent does not autonomously skip gates.

## What this teaches

1. **Traceability** — GitHub Issue number threads through every artifact directory
2. **Separation of concerns** — Spec, plan, code, validation, and review are distinct review surfaces
3. **Determinism over autonomy** — Skills are procedures with human approval gates, not open-ended agents
4. **Least privilege** — Vault policies are generated from Issue fields and reviewed before implementation
5. **Evidence for auditors** — Validation reports and Bugbot findings are committed artifacts
6. **Local parity** — Same Terraform modules run on Vault dev and would target real clusters via environment tfvars

## Related

PKI role module pattern adapted from [terraform-vault-gha-cicd](https://github.com/nhsy-hcp/terraform-vault-gha-cicd). This repo uses a simpler Vault-managed root (`pki`) + intermediate (`pki-int`) chain suitable for local demos.

## Demo

Follow [docs/demo-walkthrough.md](docs/demo-walkthrough.md) for a ~15 minute end-to-end walkthrough. The golden example at `requests/GH-001-pki-role-helloworld/` is pre-built (PKI role for `helloworld.example.com`); create GitHub Issue #2 for a live demo (see [docs/github-issue-setup.md](docs/github-issue-setup.md)).

## Licence

[MPL-2.0](LICENSE)
