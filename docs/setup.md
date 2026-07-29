# Setup Guide

Everything in this repository runs locally. No cloud resources are provisioned.

## Prerequisites

| Tool | Minimum version | Install |
|------|-----------------|---------|
| Docker | 24+ | [docker.com](https://www.docker.com/) |
| Kind | 0.22+ | `brew install kind` |
| kubectl | 1.28+ | `brew install kubectl` |
| Helm | 3.14+ | `brew install helm` |
| Terraform | 1.5+ | `brew install terraform` |
| Go | 1.21+ | `brew install go` |
| Task | 3.x+ | `brew install go-task` |
| tflint | 0.50+ | `brew install tflint` (optional) |
| Vault CLI | 1.15+ | `brew install vault` (optional) |

## Environment configuration

```bash
cp .env.example .env
# Edit .env with your GitHub owner and repo values
```

Never commit `.env`. Vault credentials for dev mode are documented in bootstrap output (`root` token).

## Bootstrap local platform

```bash
task up
```

This will:

1. Create a Kind cluster named `pe-copilot`
2. Install Vault in dev mode via Helm
3. Port-forward Vault to `http://127.0.0.1:8200`
4. Create a service account token secret for Kubernetes auth
5. Apply platform Terraform (Kubernetes auth backend + KV mount)

Verify:

```bash
kubectl get pods -n vault --context kind-pe-copilot
curl -s http://127.0.0.1:8200/v1/sys/health | jq .
```

## Run tests

```bash
task test:local
```

Terratest applies the `vault-service-onboard` module against local Vault and verifies policy and auth role creation.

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
task validate REQUEST=GH-001-payments-api
```

If Vault is not reachable, run `./scripts/ensure-vault-ready.sh` or `task up` first.

## Teardown

```bash
task down
```

This stops the port-forward and deletes the Kind cluster.
