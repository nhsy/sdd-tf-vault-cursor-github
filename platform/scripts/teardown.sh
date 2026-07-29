#!/usr/bin/env bash
# Tear down local Vault dev server (Docker container or CLI process).
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP_DIR="${ROOT_DIR}/.tmp"
STATE_FILE="${TMP_DIR}/platform-state"
VAULT_CONTAINER_NAME="${VAULT_CONTAINER_NAME:-vault-dev}"

log() { echo "[teardown] $*"; }

VAULT_DEV_MODE="docker"
if [ -f "${STATE_FILE}" ]; then
  # shellcheck disable=SC1090
  source "${STATE_FILE}" 2>/dev/null || true
fi

case "${VAULT_DEV_MODE}" in
  docker)
    if docker ps -a --format '{{.Names}}' 2>/dev/null | grep -qx "${VAULT_CONTAINER_NAME:-vault-dev}"; then
      log "Stopping and removing Vault container '${VAULT_CONTAINER_NAME:-vault-dev}'..."
      docker stop "${VAULT_CONTAINER_NAME:-vault-dev}" 2>/dev/null || true
      docker rm "${VAULT_CONTAINER_NAME:-vault-dev}" 2>/dev/null || true
    else
      log "Vault container '${VAULT_CONTAINER_NAME:-vault-dev}' not found; nothing to remove"
    fi
    ;;
  cli)
    if [ -n "${VAULT_PID:-}" ] && kill -0 "${VAULT_PID}" 2>/dev/null; then
      log "Stopping Vault dev server (pid ${VAULT_PID})..."
      kill "${VAULT_PID}" 2>/dev/null || true
    else
      log "Vault dev server process not running; nothing to stop"
    fi
    ;;
esac

rm -f "${STATE_FILE}"
log "Teardown complete."
