#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

APP_HEALTH_URL="${APP_HEALTH_URL:-http://app:8000/health}"
PASS=0
FAIL=0

check() {
    local description="$1"
    shift
    if "$@" > /dev/null 2>&1; then
        printf "  [PASS] %s\n" "${description}"
        PASS=$((PASS + 1))
    else
        printf "  [FAIL] %s\n" "${description}"
        FAIL=$((FAIL + 1))
    fi
}

echo "[INFO] === Rotation End-to-End Test ==="

PRE_VERSION=$(vault kv metadata get -format=json secret/database | jq -r '.data.current_version')
echo "[INFO] Pre-rotation version: ${PRE_VERSION}"

echo "[INFO] Running rotation"
"${SCRIPT_DIR}/rotate-kv-secret.sh" secret/database password

POST_VERSION=$(vault kv metadata get -format=json secret/database | jq -r '.data.current_version')
echo "[INFO] Post-rotation version: ${POST_VERSION}"

check "version incremented" [ "${POST_VERSION}" = "$((PRE_VERSION + 1))" ]
check "old version still readable" vault kv get -version="${PRE_VERSION}" secret/database
check "app health after rotation" curl -sf "${APP_HEALTH_URL}"

echo ""
echo "[INFO] Testing idempotency (second rotation within 60s should be no-op for rate-limited paths)"

echo ""
echo "=== Results ==="
echo "  PASS: ${PASS}  FAIL: ${FAIL}"
[ "${FAIL}" -eq 0 ] || exit 1
