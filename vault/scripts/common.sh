#!/usr/bin/env bash
set -euo pipefail

VAULT_ADDR="${VAULT_ADDR:-http://vault:8200}"
export VAULT_ADDR

die() {
    echo "[ERROR] $*" >&2
    exit 1
}

wait_for_vault() {
    local retries=30
    local count=0
    until vault status -address="${VAULT_ADDR}" > /dev/null 2>&1; do
        count=$((count + 1))
        [ $count -ge $retries ] && die "Vault did not become available after ${retries} attempts"
        echo "[INFO] Waiting for Vault... (${count}/${retries})"
        sleep 2
    done
}

require_env() {
    local var="$1"
    [ -z "${!var:-}" ] && die "Required environment variable ${var} is not set"
}
