#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

APP_HEALTH_URL="${APP_HEALTH_URL:-http://app:8000/health}"

echo "[INFO] Generating new wrapped secret_id"
NEW_WRAP_TOKEN=$(WRAP_TTL=60s "${SCRIPT_DIR}/deliver-secret-id.sh" | tail -1)

echo "[INFO] Verifying app health before rotation"
if curl -sf "${APP_HEALTH_URL}" > /dev/null 2>&1; then
    echo "[INFO] App is healthy, proceeding"
else
    echo "[WARN] App health check failed, aborting rotation"
    exit 1
fi

echo "[INFO] New wrapping token ready for delivery"
echo "[INFO] Deliver via secure channel: ${NEW_WRAP_TOKEN}"
