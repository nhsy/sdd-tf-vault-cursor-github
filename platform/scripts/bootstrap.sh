#!/usr/bin/env bash
# Bootstrap local Vault dev mode (Docker or CLI).
# Requires: docker (VAULT_DEV_MODE=docker) or vault CLI (VAULT_DEV_MODE=cli)
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP_DIR="${ROOT_DIR}/.tmp"
STATE_FILE="${TMP_DIR}/platform-state"
VAULT_DEV_LOG="${TMP_DIR}/vault-dev.log"
VAULT_DEV_MODE="${VAULT_DEV_MODE:-docker}"
VAULT_CONTAINER_NAME="${VAULT_CONTAINER_NAME:-vault-dev}"
VAULT_IMAGE="${VAULT_IMAGE:-hashicorp/vault:1.20.4}"
VAULT_ADDR="${VAULT_ADDR:-http://127.0.0.1:8200}"
VAULT_DEV_ROOT_TOKEN_ID="${VAULT_DEV_ROOT_TOKEN_ID:-root}"
VAULT_TOKEN="${VAULT_TOKEN:-${VAULT_DEV_ROOT_TOKEN_ID}}"
# Publish on loopback only: this is a dev-mode Vault with a well-known root
# token and must never be reachable from other hosts.
VAULT_PUBLISH_ADDR="${VAULT_PUBLISH_ADDR:-127.0.0.1}"

log() { echo "[bootstrap] $*"; }
die() { echo "[bootstrap] ERROR: $*" >&2; exit 1; }

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "Missing required command: $1"
}

vault_healthy() {
  curl -sf "${VAULT_ADDR}/v1/sys/health" >/dev/null 2>&1
}

wait_for_vault() {
  for _ in $(seq 1 15); do
    if vault_healthy; then
      return 0
    fi
    sleep 1
  done
  return 1
}

# Writes the dev-mode state file. Extra arguments are appended verbatim as
# KEY=VALUE lines. The file holds the root token, so it is created 0600.
write_state_file() {
  rm -f "${STATE_FILE}"
  (
    umask 077
    {
      printf 'VAULT_DEV_MODE=%s\n' "${VAULT_DEV_MODE}"
      printf 'VAULT_ADDR=%s\n' "${VAULT_ADDR}"
      printf 'VAULT_DEV_ROOT_TOKEN_ID=%s\n' "${VAULT_DEV_ROOT_TOKEN_ID}"
      printf 'VAULT_TOKEN=%s\n' "${VAULT_TOKEN}"
      if [ "$#" -gt 0 ]; then
        printf '%s\n' "$@"
      fi
    } > "${STATE_FILE}"
  )
}

if vault_healthy; then
  log "Vault already reachable at ${VAULT_ADDR}"
  exit 0
fi

mkdir -p "${TMP_DIR}"

case "${VAULT_DEV_MODE}" in
  docker)
    require_cmd docker
    if ! docker info >/dev/null 2>&1; then
      die "Docker is not running. Start Docker and retry."
    fi

    start_or_create_container() {
      if docker ps -a --format '{{.Names}}' | grep -qx "${VAULT_CONTAINER_NAME}"; then
        if docker ps --format '{{.Names}}' | grep -qx "${VAULT_CONTAINER_NAME}"; then
          log "Vault container '${VAULT_CONTAINER_NAME}' already running"
        else
          log "Starting existing Vault container '${VAULT_CONTAINER_NAME}'..."
          docker start "${VAULT_CONTAINER_NAME}"
        fi
      else
        log "Creating Vault dev container '${VAULT_CONTAINER_NAME}'..."
        docker run -d \
          --name "${VAULT_CONTAINER_NAME}" \
          -p "${VAULT_PUBLISH_ADDR}:8200:8200" \
          -e VAULT_DEV_ROOT_TOKEN_ID="${VAULT_DEV_ROOT_TOKEN_ID}" \
          -e VAULT_DEV_LISTEN_ADDRESS=0.0.0.0:8200 \
          "${VAULT_IMAGE}" \
          server -dev
      fi
    }

    start_or_create_container

    if ! wait_for_vault; then
      log "Vault container not healthy; recreating with ${VAULT_IMAGE} dev mode..."
      docker stop "${VAULT_CONTAINER_NAME}" 2>/dev/null || true
      docker rm "${VAULT_CONTAINER_NAME}" 2>/dev/null || true
      docker run -d \
        --name "${VAULT_CONTAINER_NAME}" \
        -p "${VAULT_PUBLISH_ADDR}:8200:8200" \
        -e VAULT_DEV_ROOT_TOKEN_ID="${VAULT_DEV_ROOT_TOKEN_ID}" \
        -e VAULT_DEV_LISTEN_ADDRESS=0.0.0.0:8200 \
        "${VAULT_IMAGE}" \
        server -dev
      wait_for_vault || die "Vault not reachable at ${VAULT_ADDR} after recreate"
    fi

    write_state_file "VAULT_CONTAINER_NAME=${VAULT_CONTAINER_NAME}"
    ;;

  cli)
    require_cmd vault
    require_cmd curl

    VAULT_PID=""
    if [ -f "${STATE_FILE}" ]; then
      # shellcheck disable=SC1090
      source "${STATE_FILE}" 2>/dev/null || true
    fi

    if [ -n "${VAULT_PID:-}" ] && kill -0 "${VAULT_PID}" 2>/dev/null; then
      log "Vault dev server already running (pid ${VAULT_PID})"
    else
      log "Starting Vault dev server via CLI..."
      nohup vault server -dev \
        -dev-root-token-id="${VAULT_DEV_ROOT_TOKEN_ID}" \
        -dev-listen-address=127.0.0.1:8200 \
        >> "${VAULT_DEV_LOG}" 2>&1 &
      VAULT_PID=$!
      disown "${VAULT_PID}" 2>/dev/null || true
    fi

    wait_for_vault || die "Vault not reachable at ${VAULT_ADDR}"

    write_state_file "VAULT_PID=${VAULT_PID}"
    ;;

  *)
    die "Invalid VAULT_DEV_MODE='${VAULT_DEV_MODE}'. Use 'docker' or 'cli'."
    ;;
esac

log "Bootstrap complete."
log "  VAULT_DEV_MODE=${VAULT_DEV_MODE}"
log "  VAULT_ADDR=${VAULT_ADDR}"
log "  VAULT_TOKEN written to ${STATE_FILE} (not echoed)"
log ""
log "Next: task up   # apply platform Terraform (PKI root + intermediate CA)"
