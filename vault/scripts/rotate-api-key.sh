#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

KEY_NAME="${1:?Usage: $0 <key-name>}"
APP_HEALTH_URL="${APP_HEALTH_URL:-http://app:8000/health}"
ROTATED_BY="${ROTATED_BY:-rotation-service}"

echo "[INFO] Starting zero-downtime rotation for api-keys/${KEY_NAME}"

echo "[INFO] Step 1: verify app is healthy before rotation"
curl -sf "${APP_HEALTH_URL}" > /dev/null || die "App health check failed, aborting rotation"

echo "[INFO] Step 2: generate new key value"
NEW_KEY=$(openssl rand -hex 32)

echo "[INFO] Step 3: dual-write — write to staging path"
vault kv put "secret/api-keys/${KEY_NAME}-new" value="${NEW_KEY}"

echo "[INFO] Step 4: verify app still healthy during dual-write window"
curl -sf "${APP_HEALTH_URL}" > /dev/null || die "App degraded during rotation, keeping old key"

echo "[INFO] Step 5: promote new key to primary path"
vault kv patch secret/api-keys "${KEY_NAME}=${NEW_KEY}"

echo "[INFO] Step 6: verify app healthy with new key"
sleep 2
curl -sf "${APP_HEALTH_URL}" > /dev/null || {
    echo "[WARN] App unhealthy after rotation, consider rollback"
    exit 1
}

echo "[INFO] Step 7: remove staging path"
vault kv delete "secret/api-keys/${KEY_NAME}-new"

echo "[INFO] Step 8: write rotation audit log"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
vault kv put "secret/rotation-log/${KEY_NAME}" \
    timestamp="${TIMESTAMP}" \
    rotated_by="${ROTATED_BY}" \
    key_name="${KEY_NAME}"

echo "[INFO] Rotation complete for ${KEY_NAME}"
