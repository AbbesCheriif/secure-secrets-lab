#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

require_env VAULT_TOKEN

POSTGRES_HOST="${POSTGRES_HOST:-postgres}"
POSTGRES_PORT="${POSTGRES_PORT:-5432}"
POSTGRES_DB="${POSTGRES_DB:-appdb}"
VAULT_ADMIN_PASSWORD="${VAULT_ADMIN_PASSWORD:-changeme_vault_manages_this}"

echo "[INFO] Enabling database secrets engine"
vault secrets enable database 2>/dev/null || echo "[INFO] Database engine already enabled"

echo "[INFO] Configuring PostgreSQL connection"
vault write database/config/postgresql \
    plugin_name="postgresql-database-plugin" \
    connection_url="postgresql://{{username}}:{{password}}@${POSTGRES_HOST}:${POSTGRES_PORT}/${POSTGRES_DB}" \
    allowed_roles="app-role,readonly-role" \
    username="vault_admin" \
    password="${VAULT_ADMIN_PASSWORD}" \
    password_authentication="scram-sha-256"

echo "[INFO] Configuring app-role dynamic credential role"
vault write database/roles/app-role \
    db_name="postgresql" \
    creation_statements="CREATE ROLE \"{{name}}\" WITH LOGIN PASSWORD '{{password}}' VALID UNTIL '{{expiration}}' INHERIT; GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO \"{{name}}\";" \
    revocation_statements="REVOKE ALL PRIVILEGES ON ALL TABLES IN SCHEMA public FROM \"{{name}}\"; DROP ROLE IF EXISTS \"{{name}}\";" \
    default_ttl="1h" \
    max_ttl="24h"

echo "[INFO] Testing dynamic credential generation"
vault read -format=json database/creds/app-role | jq '{username: .data.username, lease_duration: .lease_duration, lease_id: .lease_id}'

echo "[INFO] Database secrets engine configured"
