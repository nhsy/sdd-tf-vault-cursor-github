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

# terraform/platform sets the provider token explicitly from var.vault_token,
# which takes precedence over the VAULT_TOKEN env default, so the dev token has
# to arrive as TF_VAR_*.
export TF_VAR_vault_addr="${VAULT_ADDR}"
export TF_VAR_vault_token="${VAULT_TOKEN}"
export VAULT_ADDR VAULT_TOKEN

echo "[platform] Applying platform Terraform against ${VAULT_ADDR}"
cd "${ROOT_DIR}/terraform/platform"
terraform init -input=false
terraform apply -input=false -auto-approve
