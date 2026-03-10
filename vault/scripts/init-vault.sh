#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

INIT_OUTPUT_DIR="${VAULT_INIT_DIR:-/vault/init}"
INIT_OUTPUT_FILE="${INIT_OUTPUT_DIR}/init-output.txt"

wait_for_vault

if vault status -format=json | jq -e '.initialized' | grep -q true; then
    echo "[INFO] Vault already initialized, skipping"
    exit 0
fi

mkdir -p "${INIT_OUTPUT_DIR}"

echo "[INFO] Initializing Vault with 5 key shares, threshold 3"
vault operator init \
    -key-shares=5 \
    -key-threshold=3 \
    -format=json > "${INIT_OUTPUT_FILE}"

echo ""
echo "============================================================"
echo "  WARNING: STORE UNSEAL KEYS IN AN HSM IN PRODUCTION"
echo "  vault/init/ is gitignored — never commit these files"
echo "============================================================"
echo ""

for i in 0 1 2; do
    key=$(jq -r ".unseal_keys_b64[${i}]" "${INIT_OUTPUT_FILE}")
    echo "[INFO] Unsealing with key share $((i + 1))/3"
    vault operator unseal "${key}"
done

ROOT_TOKEN=$(jq -r '.root_token' "${INIT_OUTPUT_FILE}")
export VAULT_TOKEN="${ROOT_TOKEN}"

echo "[INFO] Vault initialized and unsealed successfully"
echo "[INFO] Root token stored at ${INIT_OUTPUT_FILE}"

"${SCRIPT_DIR}/enable-audit.sh"
