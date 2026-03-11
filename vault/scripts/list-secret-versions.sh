#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

SECRET_PATH="${1:-secret/database}"
VERSION="${2:-}"

echo "[INFO] Metadata for ${SECRET_PATH}:"
vault kv metadata get "${SECRET_PATH}"

if [ -n "${VERSION}" ]; then
    echo ""
    echo "[INFO] Reading version ${VERSION}:"
    vault kv get -version="${VERSION}" -format=json "${SECRET_PATH}" | jq '{version: .data.metadata.version, created_time: .data.metadata.created_time, keys: (.data.data | keys)}'
fi

echo ""
echo "[INFO] Soft-delete demonstration (version is recoverable):"
echo "  vault kv delete ${SECRET_PATH}          # soft delete"
echo "  vault kv undelete -versions=N ${SECRET_PATH}  # recover"
echo "  vault kv destroy -versions=N ${SECRET_PATH}   # permanent"
