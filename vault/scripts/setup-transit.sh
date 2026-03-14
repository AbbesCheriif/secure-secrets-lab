#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

echo "[INFO] Enabling Transit secrets engine"
vault secrets enable transit 2>/dev/null || echo "[INFO] Transit already enabled"

echo "[INFO] Creating app-encryption-key (aes256-gcm96)"
vault write transit/keys/app-encryption-key \
    type="aes256-gcm96" \
    exportable="false" \
    allow_plaintext_backup="false"

echo "[INFO] Configuring key policy"
vault write transit/keys/app-encryption-key/config \
    min_decryption_version=1 \
    deletion_allowed=false

echo "[INFO] Testing encrypt/decrypt round-trip"
PLAINTEXT_B64=$(echo -n "vault-transit-test" | base64)
CIPHERTEXT=$(vault write -format=json transit/encrypt/app-encryption-key \
    plaintext="${PLAINTEXT_B64}" | jq -r '.data.ciphertext')
echo "  Ciphertext: ${CIPHERTEXT:0:40}..."

DECRYPTED_B64=$(vault write -format=json transit/decrypt/app-encryption-key \
    ciphertext="${CIPHERTEXT}" | jq -r '.data.plaintext')
DECRYPTED=$(echo "${DECRYPTED_B64}" | base64 --decode)
echo "  Decrypted: ${DECRYPTED}"

[ "${DECRYPTED}" = "vault-transit-test" ] && echo "[INFO] Round-trip successful" || { echo "[ERROR] Decrypt mismatch"; exit 1; }
