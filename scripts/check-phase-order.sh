#!/usr/bin/env bash
# Validate phase order gates for a request directory.
#
# Usage: check-phase-order.sh <request-id> [max-phase]
#
# max-phase (01-07, default 07) limits which gates are enforced. Validation
# passes 04 so that re-validating a request whose previous verdict was FAIL is
# not blocked by its own stale phase 05-07 artifacts.
set -euo pipefail

REQUEST="${1:?Usage: check-phase-order.sh <request-id> [max-phase]}"
MAX_PHASE="${2:-07}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REQ_DIR="${ROOT_DIR}/requests/${REQUEST}"

die() { echo "[check-phase] ERROR: $*" >&2; exit 1; }

[ -d "${REQ_DIR}" ] || die "Request directory not found: ${REQ_DIR}"
[[ "${MAX_PHASE}" =~ ^0[1-7]$ ]] || die "max-phase must be 01-07, got '${MAX_PHASE}'"

# Enforce this gate only when its phase is within the requested ceiling.
in_scope() { [ "$1" -le "$((10#${MAX_PHASE}))" ]; }

# A sign-off table row is approved when its approval column holds ☑, ✓ or yes.
has_approval() {
  local file="$1"
  [ -f "${file}" ] || return 1
  grep -qE '^\|[^|]*\|[^|]*\|[[:space:]]*(☑|✓|yes)[[:space:]]*\|' "${file}"
}

# The verdict lives in the report header row: | **Status** | PASS |
# Do not grep the whole file: the verdict checklist always contains both the
# words PASS and FAIL regardless of outcome.
validation_passed() {
  local file="$1"
  [ -f "${file}" ] || return 1
  grep -qE '^\|[[:space:]]*\*\*Status\*\*[[:space:]]*\|[[:space:]]*PASS' "${file}"
}

# Phase 02 requires approved spec
if in_scope 2 && [ -f "${REQ_DIR}/02-plan/plan.md" ]; then
  [ -f "${REQ_DIR}/01-spec/spec.md" ] || die "02-plan exists but 01-spec/spec.md missing"
  has_approval "${REQ_DIR}/01-spec/spec.md" || die "02-plan exists but spec sign-off not marked approved"
fi

# Phase 03 requires approved plan. Only count Terraform sources: an init'd
# directory always holds .terraform/ and a lock file.
if in_scope 3 && compgen -G "${REQ_DIR}/03-terraform/*.tf" >/dev/null; then
  [ -f "${REQ_DIR}/02-plan/plan.md" ] || die "03-terraform exists but 02-plan/plan.md missing"
  has_approval "${REQ_DIR}/02-plan/plan.md" || die "03-terraform exists but plan sign-off not marked approved"
fi

# Phase 04 requires terraform
if in_scope 4 && [ -f "${REQ_DIR}/04-validation/report.md" ]; then
  [ -f "${REQ_DIR}/03-terraform/main.tf" ] || die "04-validation exists but 03-terraform/main.tf missing"
fi

# Phase 05 requires validation pass
if in_scope 5 && [ -f "${REQ_DIR}/05-review/bugbot.md" ]; then
  [ -f "${REQ_DIR}/04-validation/report.md" ] || die "05-review exists but 04-validation/report.md missing"
  validation_passed "${REQ_DIR}/04-validation/report.md" || die "05-review exists but validation verdict is not PASS"
fi

# Phase 06 requires bugbot review
if in_scope 6 && [ -f "${REQ_DIR}/06-pr/metadata.json" ]; then
  [ -f "${REQ_DIR}/05-review/bugbot.md" ] || die "06-pr exists but 05-review/bugbot.md missing"
fi

# Phase 07 requires PR metadata
if in_scope 7 && [ -f "${REQ_DIR}/07-issue-close/comment.md" ]; then
  [ -f "${REQ_DIR}/06-pr/metadata.json" ] || die "07-issue-close exists but 06-pr/metadata.json missing"
fi

echo "[check-phase] Phase order OK for ${REQUEST} (gates 01-${MAX_PHASE})"
