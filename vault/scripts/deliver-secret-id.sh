#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

WRAP_TTL="${WRAP_TTL:-120s}"

echo "[INFO] Generating wrapped secret_id (TTL=${WRAP_TTL})"
WRAP_RESPONSE=$(vault write \
    -wrap-ttl="${WRAP_TTL}" \
    -format=json \
    -f auth/approle/role/fastapi-app/secret-id)

WRAPPING_TOKEN=$(echo "${WRAP_RESPONSE}" | jq -r '.wrap_info.token')
WRAPPING_ACCESSOR=$(echo "${WRAP_RESPONSE}" | jq -r '.wrap_info.accessor')
WRAPPING_TTL=$(echo "${WRAP_RESPONSE}" | jq -r '.wrap_info.ttl')

echo "[INFO] Wrapping token accessor: ${WRAPPING_ACCESSOR}"
echo "[INFO] Wrapping token TTL: ${WRAPPING_TTL}s"
echo "[INFO] Wrapping token (deliver this to the application):"
echo "${WRAPPING_TOKEN}"
