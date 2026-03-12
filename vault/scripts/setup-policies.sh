#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

POLICY_DIR="${SCRIPT_DIR}/../policies"

echo "[INFO] Writing admin policy"
vault policy write admin "${POLICY_DIR}/admin-policy.hcl"

echo "[INFO] Writing app policy"
vault policy write app "${POLICY_DIR}/app-policy.hcl"

echo "[INFO] Writing readonly policy"
vault policy write readonly "${POLICY_DIR}/readonly-policy.hcl"

echo "[INFO] Writing rotation policy"
vault policy write rotation "${POLICY_DIR}/rotation-policy.hcl"

echo "[INFO] Active policies:"
vault policy list
