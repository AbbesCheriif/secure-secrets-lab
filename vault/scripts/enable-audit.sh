#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

echo "[INFO] Enabling primary audit log backend"
vault audit enable file path=/vault/logs/audit.log || true

echo "[INFO] Enabling secondary audit log backend"
vault audit enable -path=file2 file path=/vault/logs/audit-backup.log || true

echo "[INFO] Active audit backends:"
vault audit list -format=table
