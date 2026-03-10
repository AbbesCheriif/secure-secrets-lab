#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/common.sh"

echo "=== Vault Status ==="
vault status -format=table

echo ""
echo "=== Secrets Engines ==="
vault secrets list -format=table 2>/dev/null || echo "No secrets engines (not authenticated)"

echo ""
echo "=== Auth Methods ==="
vault auth list -format=table 2>/dev/null || echo "No auth methods listed (not authenticated)"
