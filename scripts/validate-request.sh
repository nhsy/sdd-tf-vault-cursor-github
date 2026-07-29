#!/usr/bin/env bash
# Validate Terraform for a request: phase order, fmt, validate, tflint, plan.
set -euo pipefail

REQUEST="${1:?Usage: validate-request.sh <request-id>}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REQ_DIR="${ROOT_DIR}/requests/${REQUEST}"
TF_DIR="${REQ_DIR}/03-terraform"
REPORT="${REQ_DIR}/04-validation/report.md"
TMP_PLAN="${REQ_DIR}/04-validation/plan.out"

VAULT_ADDR="${VAULT_ADDR:-http://127.0.0.1:8200}"
VAULT_DEV_ROOT_TOKEN_ID="${VAULT_DEV_ROOT_TOKEN_ID:-root}"
VAULT_TOKEN="${VAULT_TOKEN:-${VAULT_DEV_ROOT_TOKEN_ID}}"

log() { echo "[validate] $*"; }
die() { echo "[validate] ERROR: $*" >&2; exit 1; }

[ -d "${TF_DIR}" ] || die "Terraform directory not found: ${TF_DIR}"
[ -f "${TF_DIR}/main.tf" ] || die "main.tf not found in ${TF_DIR}"

mkdir -p "${REQ_DIR}/04-validation"

# Ensure Vault is reachable when platform is bootstrapped
if [ -f "${ROOT_DIR}/.tmp/platform-state" ]; then
  "${ROOT_DIR}/scripts/ensure-vault-ready.sh" >/dev/null 2>&1 || true
  # shellcheck disable=SC1091
  source "${ROOT_DIR}/.tmp/platform-state"
  VAULT_TOKEN="${VAULT_TOKEN:-${VAULT_DEV_ROOT_TOKEN_ID:-root}}"
fi

# Gates 01-04 only: enforcing 05-07 here would block re-validating a request
# whose previous verdict was FAIL.
log "Checking phase order..."
if "${ROOT_DIR}/scripts/check-phase-order.sh" "${REQUEST}" 04; then
  PHASE_RESULT="PASS"
else
  die "Phase order check failed for ${REQUEST}; fix the phase gates before validating"
fi

FMT_RESULT="SKIP"
VALIDATE_RESULT="SKIP"
TFLINT_RESULT="SKIP"
PLAN_RESULT="SKIP"
AUTH_RESULT="SKIP"
MOUNT_RESULT="SKIP"
PLAN_SUMMARY=""
FMT_NOTES=""
AUTH_NOTES=""
MOUNT_NOTES=""
VERDICT="FAIL"

# A request never creates its PKI mount, and Vault rejects a role whose backend
# does not exist. Terraform cannot catch that at plan time, so check the mounts
# the plan actually targets rather than assuming the platform layer is applied.
check_pki_mounts() {
  local mounts backends missing="" backend
  if ! command -v jq >/dev/null 2>&1; then
    MOUNT_RESULT="SKIP (jq not installed)"
    return 0
  fi
  if ! mounts="$(curl -sf -H "X-Vault-Token: ${VAULT_TOKEN}" \
    "${VAULT_ADDR}/v1/sys/mounts" 2>/dev/null)"; then
    MOUNT_RESULT="SKIP (cannot list mounts)"
    return 0
  fi
  backends="$(terraform show -json "${TMP_PLAN}.tfplan" 2>/dev/null | jq -r '
    [.. | objects | select(.type? == "vault_pki_secret_backend_role")
       | .values.backend // empty] | unique | .[]' 2>/dev/null || true)"
  if [ -z "${backends}" ]; then
    MOUNT_RESULT="SKIP (no PKI role in plan)"
    return 0
  fi
  while IFS= read -r backend; do
    [ -n "${backend}" ] || continue
    # sys/mounts keys carry a trailing slash, e.g. "pki-int/".
    if ! printf '%s' "${mounts}" \
      | jq -e --arg p "${backend}/" '.data | has($p)' >/dev/null 2>&1; then
      missing="${missing}${backend} "
    fi
  done <<< "${backends}"
  if [ -n "${missing}" ]; then
    MOUNT_RESULT="FAIL"
    MOUNT_NOTES="Missing in Vault: ${missing% }. Run \`task up\` to apply the platform layer."
  else
    MOUNT_RESULT="PASS"
    MOUNT_NOTES="Present: $(echo "${backends}" | tr '\n' ' ' | sed 's/[[:space:]]*$//')"
  fi
}

cd "${TF_DIR}"

# Report formatting honestly and never rewrite the request during validation:
# a silent fix here would leave already-staged files unformatted and fail CI.
log "Running terraform fmt -check..."
FMT_OUTPUT="$(terraform fmt -check -recursive -list=true . 2>&1)" && FMT_STATUS=0 || FMT_STATUS=$?
if [ "${FMT_STATUS}" -eq 0 ]; then
  FMT_RESULT="PASS"
else
  FMT_RESULT="FAIL"
  FMT_NOTES="Unformatted: $(echo "${FMT_OUTPUT}" | tr '\n' ' ' | sed 's/[[:space:]]*$//'). Run \`task fmt\`."
  log "Unformatted files: ${FMT_OUTPUT}"
fi

log "Running terraform init..."
terraform init -backend=false -input=false >/dev/null

log "Running terraform validate..."
if terraform validate; then
  VALIDATE_RESULT="PASS"
else
  VALIDATE_RESULT="FAIL"
fi

if command -v tflint >/dev/null 2>&1; then
  log "Running tflint..."
  if tflint --init >/dev/null 2>&1 && tflint; then
    TFLINT_RESULT="PASS"
  else
    TFLINT_RESULT="FAIL"
  fi
else
  TFLINT_RESULT="SKIP (not installed)"
fi

if curl -sf "${VAULT_ADDR}/v1/sys/health" >/dev/null 2>&1; then
  # The Vault provider authenticates from these environment variables.
  # Dev mode only: in production inject credentials from a secrets manager.
  export VAULT_ADDR VAULT_TOKEN

  # sys/health is unauthenticated, and a plan for a new request is all creates,
  # so Terraform makes no Vault API calls and succeeds even with a bad token.
  # Without this check a PASS verdict would say nothing about whether apply works.
  log "Checking Vault credentials..."
  if curl -sf -H "X-Vault-Token: ${VAULT_TOKEN}" \
    "${VAULT_ADDR}/v1/auth/token/lookup-self" >/dev/null 2>&1; then
    AUTH_RESULT="PASS"
  else
    AUTH_RESULT="FAIL"
    AUTH_NOTES="Token rejected by ${VAULT_ADDR}. Re-run \`task up\` to refresh credentials."
  fi

  log "Running terraform plan against ${VAULT_ADDR}..."
  if terraform plan -input=false -no-color -out="${TMP_PLAN}.tfplan" > "${TMP_PLAN}" 2>&1; then
    PLAN_RESULT="PASS"
    # Keep the committed excerpt to the resource/output totals. The full plan
    # stays in the gitignored plan.out, and the trailer is dropped because it
    # embeds absolute local paths.
    PLAN_SUMMARY="$(awk '
      /^Plan:/ { keep = 1 }
      keep && (/^─/ || /^Saved the plan to:/) { exit }
      keep' "${TMP_PLAN}" | head -30)"
  else
    PLAN_RESULT="FAIL"
    PLAN_SUMMARY="$(tail -30 "${TMP_PLAN}")"
  fi
  # Keep the plan text from breaking out of the fenced block below.
  PLAN_SUMMARY="${PLAN_SUMMARY//\`\`\`/---}"

  if [ "${PLAN_RESULT}" = "PASS" ] && [ "${AUTH_RESULT}" = "PASS" ]; then
    log "Checking PKI mounts targeted by the plan..."
    check_pki_mounts
  fi
else
  PLAN_RESULT="SKIP (Vault unreachable at ${VAULT_ADDR})"
  PLAN_SUMMARY="Run 'task up' to enable plan validation."
fi

if [[ "${FMT_RESULT}" == "PASS" ]] && [[ "${VALIDATE_RESULT}" == "PASS" ]] \
   && [[ "${TFLINT_RESULT}" != "FAIL" ]] && [[ "${AUTH_RESULT}" != "FAIL" ]] \
   && [[ "${MOUNT_RESULT}" != "FAIL" ]]; then
  if [[ "${PLAN_RESULT}" == "PASS" ]]; then
    VERDICT="PASS"
  elif [[ "${PLAN_RESULT}" == SKIP* ]]; then
    VERDICT="PASS (plan skipped — Vault unavailable)"
  fi
fi

TIMESTAMP="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"

cat > "${REPORT}" <<EOF
# Validation Report

| Field | Value |
|-------|-------|
| **Request** | ${REQUEST} |
| **Generated by** | \`scripts/validate-request.sh\` |
| **Timestamp** | ${TIMESTAMP} |
| **Status** | ${VERDICT} |

## Results

| Check | Result | Notes |
|-------|--------|-------|
| \`check-phase-order.sh\` | ${PHASE_RESULT} | Gates 01-04 |
| \`terraform fmt -check\` | ${FMT_RESULT} | ${FMT_NOTES} |
| \`terraform validate\` | ${VALIDATE_RESULT} | |
| \`tflint\` | ${TFLINT_RESULT} | |
| \`terraform plan\` | ${PLAN_RESULT} | Vault: ${VAULT_ADDR}. Static: a new request plans only creates, so no API calls |
| Vault credentials | ${AUTH_RESULT} | ${AUTH_NOTES} |
| PKI mount present | ${MOUNT_RESULT} | ${MOUNT_NOTES} |

## Plan summary

\`\`\`
${PLAN_SUMMARY}
\`\`\`

## Verdict

- $([[ "${VERDICT}" == PASS* ]] && echo "[x]" || echo "[ ]") PASS — proceed to Bugbot review
- $([[ "${VERDICT}" != PASS* ]] && echo "[x]" || echo "[ ]") FAIL — fix issues before review
EOF

log "Report written to ${REPORT}"
log "Verdict: ${VERDICT}"

[[ "${VERDICT}" == PASS* ]] || exit 1
