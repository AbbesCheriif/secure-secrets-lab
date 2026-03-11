#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

echo "[INFO] Creating app token role"
vault write auth/token/roles/app-role \
    allowed_policies="app-policy" \
    ttl="1h" \
    max_ttl="24h" \
    renewable=true

echo "[INFO] Creating limited-use token (10 uses)"
LIMITED_TOKEN=$(vault token create \
    -role=app-role \
    -use-limit=10 \
    -format=json | jq -r '.auth.client_token')
echo "[INFO] Limited-use token created (use-limit=10)"

echo "[INFO] Creating periodic service token"
vault token create \
    -orphan=true \
    -period="1h" \
    -explicit-max-ttl="168h" \
    -display-name="service-account" \
    -format=json | jq '{token_accessor: .auth.accessor, period: .auth.lease_duration, policies: .auth.policies}'

echo "[INFO] Token lookup example:"
vault token lookup "${LIMITED_TOKEN}" -format=json | jq '{num_uses: .data.num_uses, ttl: .data.ttl, policies: .data.policies}'

vault token revoke "${LIMITED_TOKEN}"
echo "[INFO] Limited-use token revoked after demonstration"
