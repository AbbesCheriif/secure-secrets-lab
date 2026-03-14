#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

SECRET_PATH="${1:?Usage: $0 <path> <field>}"
FIELD="${2:?Usage: $0 <path> <field>}"

echo "[INFO] Reading current version of ${SECRET_PATH}"
CURRENT_VERSION=$(vault kv metadata get -format=json "${SECRET_PATH}" | jq -r '.data.current_version')
echo "[INFO] Current version: ${CURRENT_VERSION}"

NEW_VALUE=$(openssl rand -base64 32)

echo "[INFO] Writing new value for field '${FIELD}'"
vault kv patch "${SECRET_PATH}" "${FIELD}=${NEW_VALUE}"

NEW_VERSION=$(vault kv metadata get -format=json "${SECRET_PATH}" | jq -r '.data.current_version')
echo "[INFO] New version: ${NEW_VERSION}"

[ "${NEW_VERSION}" = "$((CURRENT_VERSION + 1))" ] || die "Version increment check failed: expected $((CURRENT_VERSION + 1)), got ${NEW_VERSION}"

CHECKSUM=$(echo -n "${NEW_VALUE}" | sha256sum | awk '{print $1}')
echo "[INFO] Rotation complete"
echo "  old_version: ${CURRENT_VERSION}"
echo "  new_version: ${NEW_VERSION}"
echo "  new_value_sha256: ${CHECKSUM}"
