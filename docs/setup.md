# Setup Guide

Everything in this repository runs locally. No cloud resources are provisioned.

## Prerequisites

| Tool | Minimum version | Install | Required for |
|------|-----------------|---------|--------------|
| Docker | 24+ | [docker.com](https://www.docker.com/) | `VAULT_DEV_MODE=docker` (default) |
| Vault CLI | 1.15+ | `brew install vault` | `VAULT_DEV_MODE=cli` |
| Terraform | 1.5+ | `brew install terraform` | All modes |
| Go | 1.21+ | `brew install go` | All modes |
| Task | 3.x+ | `brew install go-task` | All modes |
| tflint | 0.50+ | `brew install tflint` | Optional |

## Environment configuration

```bash
cp .env.example .env
# Edit .env with your GitHub owner and repo values
```

Never commit `.env`. Dev credentials default to `VAULT_DEV_ROOT_TOKEN_ID=root` and `VAULT_TOKEN=root` (see bootstrap output).

Key variables:

| Variable | Default | Description |
|----------|---------|-------------|
| `VAULT_DEV_MODE` | `docker` | `docker` or `cli` |
| `VAULT_CONTAINER_NAME` | `vault-dev` | Docker container name |
| `VAULT_ADDR` | `http://127.0.0.1:8200` | Vault API address |
| `VAULT_DEV_ROOT_TOKEN_ID` | `root` | Dev mode root token (Docker env and CLI `-dev-root-token-id`) |
| `VAULT_TOKEN` | `root` | Token for Terraform/API clients; must match `VAULT_DEV_ROOT_TOKEN_ID` |

## Bootstrap local platform

### Docker mode (default)

```bash
task up
```

This will:

1. Start a Vault dev container on port 8200
2. Apply platform Terraform (mounts `pki` root CA and `pki-int` intermediate CA)

### CLI mode

```bash
VAULT_DEV_MODE=cli task up
```

This will:

1. Launch `vault server -dev` in the background
2. Apply platform Terraform (mounts `pki` root CA and `pki-int` intermediate CA)

Verify (both modes):

```bash
curl -s http://127.0.0.1:8200/v1/sys/health | jq .
```

## Run tests

```bash
task test:local
```

Terratest applies the `vault-service-onboard` module against local Vault and verifies policy and PKI role creation.

## MCP configuration (Cursor)

Copy the example MCP config and fill in your token:

```bash
cp .cursor/mcp.json.example .cursor/mcp.json
```

### GitHub

1. Create a Personal Access Token with `repo` and `issues` scopes at https://github.com/settings/tokens
2. Export `GITHUB_PERSONAL_ACCESS_TOKEN` in your shell or `.env`
3. GitHub MCP runs via Docker: `ghcr.io/github/github-mcp-server`
4. Open Cursor → Settings → MCP to verify the server shows as connected
5. See [github-issue-setup.md](github-issue-setup.md) for repository and label configuration

## GitHub Issue labels

Create the following labels in your repository before using the workflow:

```bash
gh label create "vault-request" --color "0075ca" --description "Vault service onboarding request"
gh label create "service:example" --color "e4e669" --description "Service label (set per request)"
gh label create "team:example" --color "d93f0b" --description "Team label (set per request)"
gh label create "env:local" --color "0e8a16" --description "Local environment"
```

## Validate a request

```bash
task validate REQUEST=GH-001-pki-role-helloworld
```

If Vault is not reachable, run `./scripts/ensure-vault-ready.sh` or `task up` first.

## Teardown

```bash
task down
```

This stops the Vault dev server (Docker container or CLI process).
