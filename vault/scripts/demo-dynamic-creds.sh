#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

echo "[INFO] Generating 3 unique credential pairs to demonstrate dynamic secrets"
LEASE_IDS=()
for i in 1 2 3; do
    echo ""
    echo "--- Credential pair ${i} ---"
    RESULT=$(vault read -format=json database/creds/app-role)
    USERNAME=$(echo "${RESULT}" | jq -r '.data.username')
    LEASE_ID=$(echo "${RESULT}" | jq -r '.lease_id')
    LEASE_DURATION=$(echo "${RESULT}" | jq -r '.lease_duration')
    LEASE_IDS+=("${LEASE_ID}")
    echo "  username:       ${USERNAME}"
    echo "  lease_id:       ${LEASE_ID}"
    echo "  lease_duration: ${LEASE_DURATION}s"
done

echo ""
echo "[INFO] Active leases:"
vault list sys/leases/lookup/database/creds/app-role 2>/dev/null || echo "  (none listed)"

echo ""
echo "[INFO] Renewing first lease"
vault lease renew "${LEASE_IDS[0]}" -format=json | jq '{lease_id: .lease_id, lease_duration: .lease_duration}'

echo ""
echo "[INFO] Revoking second lease (immediate invalidation)"
vault lease revoke "${LEASE_IDS[1]}"
echo "  Credential ${LEASE_IDS[1]} is now invalid in PostgreSQL"

echo ""
echo "[INFO] Revoking remaining leases"
vault lease revoke "${LEASE_IDS[0]}" 2>/dev/null || true
vault lease revoke "${LEASE_IDS[2]}" 2>/dev/null || true
