#!/usr/bin/env bash
# Tear down local Vault dev server (Docker container or CLI process).
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP_DIR="${ROOT_DIR}/.tmp"
STATE_FILE="${TMP_DIR}/platform-state"
PLATFORM_STATE="${ROOT_DIR}/.terraform-platform.tfstate"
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
  *)
    log "WARNING: unknown VAULT_DEV_MODE='${VAULT_DEV_MODE}'; no Vault process was stopped."
    log "WARNING: stop it manually before removing local state."
    exit 1
    ;;
esac

# Dev mode keeps everything in memory, so removing the server discards the PKI
# mounts the platform state describes. Leaving the state behind would make the
# next 'task up' plan against resources that no longer exist.
if [ -f "${PLATFORM_STATE}" ]; then
  log "Removing stale platform Terraform state (Vault dev data is gone)..."
  rm -f "${PLATFORM_STATE}" "${PLATFORM_STATE}.backup"
fi

rm -rf "${TMP_DIR}"
log "Teardown complete."
