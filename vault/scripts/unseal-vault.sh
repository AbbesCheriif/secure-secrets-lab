#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

INIT_OUTPUT_FILE="${VAULT_INIT_DIR:-/vault/init}/init-output.txt"

[ ! -f "${INIT_OUTPUT_FILE}" ] && die "Init output not found at ${INIT_OUTPUT_FILE}"

wait_for_vault

if vault status -format=json | jq -e '.sealed' | grep -q false; then
    echo "[INFO] Vault is already unsealed"
    exit 0
fi

echo "[INFO] Unsealing Vault with 3 key shares"
for i in 0 1 2; do
    key=$(jq -r ".unseal_keys_b64[${i}]" "${INIT_OUTPUT_FILE}")
    vault operator unseal "${key}"
done

vault status -format=table
echo "[INFO] Vault unsealed successfully"
