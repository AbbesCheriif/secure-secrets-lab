#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

SECRET_PATH="${1:?Usage: $0 <vault-path> [wrap-ttl]}"
WRAP_TTL="${2:-30s}"

echo "[INFO] Wrapping secret at ${SECRET_PATH} (TTL=${WRAP_TTL})"

WRAP_RESPONSE=$(vault kv get \
    -wrap-ttl="${WRAP_TTL}" \
    -format=json \
    "${SECRET_PATH}")

WRAPPING_TOKEN=$(echo "${WRAP_RESPONSE}" | jq -r '.wrap_info.token')
WRAPPING_ACCESSOR=$(echo "${WRAP_RESPONSE}" | jq -r '.wrap_info.accessor')
WRAP_TTL_ACTUAL=$(echo "${WRAP_RESPONSE}" | jq -r '.wrap_info.ttl')

echo "[INFO] Wrapping token accessor (safe to log): ${WRAPPING_ACCESSOR}"
echo "[INFO] TTL: ${WRAP_TTL_ACTUAL}s"
echo "[INFO] Wrapping token (deliver via secure channel only):"
echo "${WRAPPING_TOKEN}"
