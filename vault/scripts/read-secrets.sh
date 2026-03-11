#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

SECRET_PATH="${1:-secret/database}"

echo "[INFO] Reading latest version of ${SECRET_PATH}"
vault kv get -format=json "${SECRET_PATH}" | jq '{path: .data.metadata.path, version: .data.metadata.version, created_time: .data.metadata.created_time}'

echo ""
echo "[INFO] Keys available (values redacted):"
vault kv get -format=json "${SECRET_PATH}" | jq '.data.data | keys'

echo ""
echo "[INFO] Version history:"
vault kv metadata get -format=json "${SECRET_PATH}" | jq '.data.versions | to_entries[] | {version: .key, created: .value.created_time, destroyed: .value.destroyed}'
