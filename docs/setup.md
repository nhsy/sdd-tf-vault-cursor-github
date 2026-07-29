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
| curl | any | preinstalled | Vault health and credential checks |
| jq | 1.6+ | `brew install jq` | PKI mount check in `task validate` |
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
| `VAULT_IMAGE` | `hashicorp/vault:1.20.4` | Pinned dev-mode image (docker mode) |
| `VAULT_PUBLISH_ADDR` | `127.0.0.1` | Host interface the container port is published on |
| `VAULT_ADDR` | `http://127.0.0.1:8200` | Vault API address |
| `VAULT_DEV_ROOT_TOKEN_ID` | `root` | Dev mode root token (Docker env and CLI `-dev-root-token-id`) |
| `VAULT_TOKEN` | `root` | Token for Terraform/API clients; must match `VAULT_DEV_ROOT_TOKEN_ID` |

`VAULT_PUBLISH_ADDR` defaults to loopback deliberately. Dev mode runs unsealed with
a well-known root token, so widening it exposes an unauthenticated-by-default Vault
to your network.

No Terraform configuration declares a `provider "vault"` block or a token variable.
The provider authenticates from `VAULT_ADDR` and `VAULT_TOKEN` in the environment,
so the token never lands in a variable, a `.tfvars` file, or Terraform state.
`scripts/apply-platform.sh` and `scripts/validate-request.sh` export them from
`.tmp/platform-state`; to run Terraform by hand, export them yourself:

```bash
export VAULT_ADDR=http://127.0.0.1:8200
export VAULT_TOKEN=root
```

Running Terraform with neither exported fails with `Invalid provider configuration`,
advising you to add a provider block. Export the two variables instead — the
absence of the block is deliberate.

The platform layer does take a `vault_addr` variable, but it is not provider
configuration: it is the base URL published in issued certificates for the CA and
CRL endpoints. `scripts/apply-platform.sh` defaults it to `VAULT_ADDR` so those
URLs point at the Vault being applied against. Override it when the client-facing
URL differs from the address you apply from:

```bash
export TF_VAR_vault_addr=https://vault.example.com
```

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

Terratest applies the `vault-service-onboard` module against local Vault and verifies:

- the policy grants only the team's KV paths and the service's PKI issue/sign paths
- the PKI role pins `allow_localhost`, `allow_ip_sans`, `allow_wildcard_certificates`
  and `client_flag` to `false`
- a token holding only the service policy can issue for the allowed domain and is
  rejected for `localhost`, wildcards, IP SANs, subdomains, and unrelated domains
- a PKI-only request (`secret_paths = []`) produces no KV stanzas at all

Each run is copied into `.tmp/terratest/` so concurrent runs never share Terraform state.
Tests skip with an actionable message if Vault is unreachable or the platform layer
has not been applied.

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

This stops the Vault dev server (Docker container or CLI process), removes `.tmp/`,
and deletes `.terraform-platform.tfstate`. Dev mode keeps everything in memory, so
the PKI mounts described by that state no longer exist once the server stops —
leaving it behind would make the next `task up` plan against phantom resources.
