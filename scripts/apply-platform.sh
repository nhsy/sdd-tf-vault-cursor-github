#!/usr/bin/env bash
# Apply the platform Terraform layer (PKI root + intermediate CA) against the
# local Vault dev server.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE_FILE="${ROOT_DIR}/.tmp/platform-state"

if [ -f "${STATE_FILE}" ]; then
  # shellcheck disable=SC1090,SC1091
  source "${STATE_FILE}"
fi

VAULT_ADDR="${VAULT_ADDR:-http://127.0.0.1:8200}"
VAULT_DEV_ROOT_TOKEN_ID="${VAULT_DEV_ROOT_TOKEN_ID:-root}"
VAULT_TOKEN="${VAULT_TOKEN:-${VAULT_DEV_ROOT_TOKEN_ID}}"

# The Vault provider authenticates from these environment variables; no provider
# block or Terraform variable carries the token.
export VAULT_ADDR VAULT_TOKEN

echo "[platform] Applying platform Terraform against ${VAULT_ADDR}"
cd "${ROOT_DIR}/terraform/platform"
terraform init -input=false
terraform apply -input=false -auto-approve
