#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

echo "[INFO] Enabling KV v2 at secret/"
vault secrets enable -path=secret kv-v2
vault secrets tune -max-lease-ttl=72h secret/

echo "[INFO] Enabling KV v2 at app-secrets/"
vault secrets enable -path=app-secrets kv-v2
vault secrets tune -max-lease-ttl=72h app-secrets/

echo "[INFO] Active secrets engines:"
vault secrets list -format=table
