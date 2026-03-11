#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

echo "[INFO] Seeding database credentials"
vault kv put secret/database \
    username="app_user" \
    password="$(openssl rand -base64 32)" \
    host="postgres" \
    port="5432" \
    name="appdb"

echo "[INFO] Seeding API keys"
vault kv put secret/api-keys \
    weather_api="$(openssl rand -hex 24)" \
    stripe_api="$(openssl rand -hex 32)" \
    sendgrid_api="$(openssl rand -hex 28)"

echo "[INFO] Seeding Redis config"
vault kv put app-secrets/redis \
    password="$(openssl rand -base64 24)" \
    host="redis" \
    port="6379"

echo "[INFO] Seeding application config"
vault kv put app-secrets/config \
    jwt_secret="$(openssl rand -base64 64)" \
    debug="false" \
    log_level="info"

echo "[INFO] Secrets seeded. Paths created:"
vault kv list secret/ 2>/dev/null || true
vault kv list app-secrets/ 2>/dev/null || true
