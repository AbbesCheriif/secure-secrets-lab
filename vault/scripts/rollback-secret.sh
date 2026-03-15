#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

SECRET_PATH="${1:?Usage: $0 <path> <version>}"
TARGET_VERSION="${2:?Usage: $0 <path> <version>}"

echo "[INFO] Rolling back ${SECRET_PATH} to version ${TARGET_VERSION}"

ROLLBACK_DATA=$(vault kv get -version="${TARGET_VERSION}" -format=json "${SECRET_PATH}" | jq '.data.data')
[ "${ROLLBACK_DATA}" = "null" ] && die "Version ${TARGET_VERSION} not found or already destroyed"

MOUNT=$(echo "${SECRET_PATH}" | cut -d/ -f1)
KEY=$(echo "${SECRET_PATH}" | cut -d/ -f2-)

echo "[INFO] Writing rollback data as new version"
echo "${ROLLBACK_DATA}" | vault kv put "${SECRET_PATH}" -

NEW_VERSION=$(vault kv metadata get -format=json "${SECRET_PATH}" | jq -r '.data.current_version')
echo "[INFO] Rollback complete: version ${TARGET_VERSION} content is now version ${NEW_VERSION}"
