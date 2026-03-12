#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

PASS=0
FAIL=0

check() {
    local description="$1"
    local expected="$2"
    shift 2
    if "$@" > /dev/null 2>&1; then
        result="ALLOW"
    else
        result="DENY"
    fi

    if [ "${result}" = "${expected}" ]; then
        printf "  [PASS] %-60s %s\n" "${description}" "${result}"
        PASS=$((PASS + 1))
    else
        printf "  [FAIL] %-60s expected=%s got=%s\n" "${description}" "${expected}" "${result}"
        FAIL=$((FAIL + 1))
    fi
}

echo "[INFO] Creating test tokens"
APP_TOKEN=$(vault token create -policy=app -ttl=5m -format=json | jq -r '.auth.client_token')
READONLY_TOKEN=$(vault token create -policy=readonly -ttl=5m -format=json | jq -r '.auth.client_token')

echo ""
echo "=== App Token Tests ==="
VAULT_TOKEN="${APP_TOKEN}" check "app can read secret/data/database"    ALLOW vault kv get secret/database
VAULT_TOKEN="${APP_TOKEN}" check "app can read app-secrets/data/config" ALLOW vault kv get app-secrets/config
VAULT_TOKEN="${APP_TOKEN}" check "app cannot write to secret/database"  DENY  vault kv put secret/database test=val
VAULT_TOKEN="${APP_TOKEN}" check "app cannot list secret/"              DENY  vault kv list secret/
VAULT_TOKEN="${APP_TOKEN}" check "app cannot access sys/"               DENY  vault sys health

echo ""
echo "=== Read-Only Token Tests ==="
VAULT_TOKEN="${READONLY_TOKEN}" check "readonly can read secret/data/database"   ALLOW vault kv get secret/database
VAULT_TOKEN="${READONLY_TOKEN}" check "readonly cannot write secret/database"    DENY  vault kv put secret/database test=val
VAULT_TOKEN="${READONLY_TOKEN}" check "readonly cannot access database engine"   DENY  vault read database/creds/app-role

vault token revoke "${APP_TOKEN}" > /dev/null 2>&1 || true
vault token revoke "${READONLY_TOKEN}" > /dev/null 2>&1 || true

echo ""
echo "=== Results ==="
echo "  PASS: ${PASS}  FAIL: ${FAIL}"

[ "${FAIL}" -eq 0 ] || exit 1
