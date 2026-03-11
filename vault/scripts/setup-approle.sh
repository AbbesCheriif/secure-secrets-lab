#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

echo "[INFO] Enabling AppRole auth method"
vault auth enable approle 2>/dev/null || echo "[INFO] AppRole already enabled"

echo "[INFO] Configuring fastapi-app role"
vault write auth/approle/role/fastapi-app \
    secret_id_ttl="10m" \
    token_ttl="1h" \
    token_max_ttl="4h" \
    token_policies="app-policy" \
    secret_id_num_uses=1 \
    token_num_uses=0

ROLE_ID=$(vault read -format=json auth/approle/role/fastapi-app/role-id | jq -r '.data.role_id')
echo "[INFO] Role ID: ${ROLE_ID}"

SECRET_ID=$(vault write -f -format=json auth/approle/role/fastapi-app/secret-id | jq -r '.data.secret_id')
echo "[INFO] Secret ID generated (single-use, 10m TTL)"

echo "[INFO] Testing AppRole login"
vault write -format=json auth/approle/login \
    role_id="${ROLE_ID}" \
    secret_id="${SECRET_ID}" | jq '{token_accessor: .auth.accessor, ttl: .auth.lease_duration, policies: .auth.policies}'

echo "[INFO] AppRole configured. Role ID is safe to embed in config. Secret ID must be delivered via response-wrapping."
