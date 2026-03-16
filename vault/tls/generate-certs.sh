#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUTPUT_DIR="${SCRIPT_DIR}"

echo "[INFO] Generating self-signed CA"
openssl genrsa -out "${OUTPUT_DIR}/vault-ca.key" 4096
openssl req -new -x509 -days 3650 \
    -key "${OUTPUT_DIR}/vault-ca.key" \
    -out "${OUTPUT_DIR}/vault-ca.crt" \
    -subj "/CN=Vault CA/O=SecureSecretsLab"

echo "[INFO] Generating Vault server key"
openssl genrsa -out "${OUTPUT_DIR}/vault.key" 2048

echo "[INFO] Generating CSR with SAN"
cat > "${OUTPUT_DIR}/vault-csr.conf" <<EOF
[req]
req_extensions = v3_req
distinguished_name = req_distinguished_name
[req_distinguished_name]
[v3_req]
subjectAltName = @alt_names
[alt_names]
DNS.1 = vault
DNS.2 = localhost
IP.1 = 127.0.0.1
EOF

openssl req -new \
    -key "${OUTPUT_DIR}/vault.key" \
    -out "${OUTPUT_DIR}/vault.csr" \
    -subj "/CN=vault/O=SecureSecretsLab" \
    -config "${OUTPUT_DIR}/vault-csr.conf"

echo "[INFO] Signing certificate with CA"
openssl x509 -req -days 365 \
    -in "${OUTPUT_DIR}/vault.csr" \
    -CA "${OUTPUT_DIR}/vault-ca.crt" \
    -CAkey "${OUTPUT_DIR}/vault-ca.key" \
    -CAcreateserial \
    -out "${OUTPUT_DIR}/vault.crt" \
    -extensions v3_req \
    -extfile "${OUTPUT_DIR}/vault-csr.conf"

rm -f "${OUTPUT_DIR}/vault.csr" "${OUTPUT_DIR}/vault-csr.conf"

echo "[INFO] TLS certificates generated:"
ls -la "${OUTPUT_DIR}"/*.crt "${OUTPUT_DIR}"/*.key 2>/dev/null
