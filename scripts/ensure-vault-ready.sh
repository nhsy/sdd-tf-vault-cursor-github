#!/usr/bin/env bash
# Ensure Vault dev server is reachable (Docker container or CLI process).
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="${ROOT_DIR}/.tmp"
STATE_FILE="${TMP_DIR}/platform-state"
VAULT_DEV_LOG="${TMP_DIR}/vault-dev.log"
VAULT_ADDR="${VAULT_ADDR:-http://127.0.0.1:8200}"
VAULT_DEV_ROOT_TOKEN_ID="${VAULT_DEV_ROOT_TOKEN_ID:-root}"
VAULT_TOKEN="${VAULT_TOKEN:-${VAULT_DEV_ROOT_TOKEN_ID}}"
VAULT_CONTAINER_NAME="${VAULT_CONTAINER_NAME:-vault-dev}"
VAULT_DEV_MODE="${VAULT_DEV_MODE:-docker}"

if [ -f "${STATE_FILE}" ]; then
  # shellcheck disable=SC1090
  source "${STATE_FILE}"
fi

if curl -sf "${VAULT_ADDR}/v1/sys/health" >/dev/null 2>&1; then
  exit 0
fi

echo "[vault-ready] Vault unreachable at ${VAULT_ADDR}; attempting restart..."

case "${VAULT_DEV_MODE}" in
  docker)
    if docker ps -a --format '{{.Names}}' 2>/dev/null | grep -qx "${VAULT_CONTAINER_NAME}"; then
      docker start "${VAULT_CONTAINER_NAME}" >/dev/null 2>&1 || true
    else
      echo "[vault-ready] ERROR: Vault container '${VAULT_CONTAINER_NAME}' not found. Run 'task up' first." >&2
      exit 1
    fi
    ;;
  cli)
    if [ -n "${VAULT_PID:-}" ] && kill -0 "${VAULT_PID}" 2>/dev/null; then
      echo "[vault-ready] Vault process ${VAULT_PID} running but not responding" >&2
      exit 1
    fi
    mkdir -p "${TMP_DIR}"
    nohup vault server -dev \
      -dev-root-token-id="${VAULT_DEV_ROOT_TOKEN_ID}" \
      -dev-listen-address=127.0.0.1:8200 \
      >> "${VAULT_DEV_LOG}" 2>&1 &
    VAULT_PID=$!
    disown "${VAULT_PID}" 2>/dev/null || true
    # Update state file with new PID. It holds the root token, so 0600.
    rm -f "${STATE_FILE}"
    (
      umask 077
      cat > "${STATE_FILE}" <<EOF
VAULT_DEV_MODE=${VAULT_DEV_MODE}
VAULT_ADDR=${VAULT_ADDR}
VAULT_DEV_ROOT_TOKEN_ID=${VAULT_DEV_ROOT_TOKEN_ID}
VAULT_TOKEN=${VAULT_TOKEN}
VAULT_PID=${VAULT_PID}
EOF
    )
    ;;
  *)
    echo "[vault-ready] ERROR: Unknown VAULT_DEV_MODE='${VAULT_DEV_MODE}'" >&2
    exit 1
    ;;
esac

for _ in $(seq 1 15); do
  if curl -sf "${VAULT_ADDR}/v1/sys/health" >/dev/null 2>&1; then
    echo "[vault-ready] Vault reachable"
    exit 0
  fi
  sleep 1
done

echo "[vault-ready] ERROR: Vault not reachable at ${VAULT_ADDR}" >&2
exit 1
