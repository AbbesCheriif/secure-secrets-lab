#!/usr/bin/env bash
set -euo pipefail

AUDIT_LOG="${AUDIT_LOG:-/vault/audit/audit.log}"
FILTER_TYPE="${1:-}"
FILTER_PATH="${2:-}"
FILTER_TOKEN="${3:-}"

[ ! -f "${AUDIT_LOG}" ] && { echo "[ERROR] Audit log not found: ${AUDIT_LOG}"; exit 1; }

QUERY='.'
[ -n "${FILTER_TYPE}" ]  && QUERY+=" | select(.type == \"${FILTER_TYPE}\")"
[ -n "${FILTER_PATH}" ]  && QUERY+=" | select(.request.path == \"${FILTER_PATH}\")"
[ -n "${FILTER_TOKEN}" ] && QUERY+=" | select(.auth.accessor == \"${FILTER_TOKEN}\")"

echo "[INFO] Parsing ${AUDIT_LOG}"
echo "[INFO] Filter: type=${FILTER_TYPE:-any} path=${FILTER_PATH:-any} token=${FILTER_TOKEN:-any}"
echo ""

jq -c "${QUERY}" "${AUDIT_LOG}" | while IFS= read -r line; do
    TYPE=$(echo "${line}" | jq -r '.type // "unknown"')
    PATH=$(echo "${line}" | jq -r '.request.path // "-"')
    OP=$(echo "${line}" | jq -r '.request.operation // "-"')
    ERROR=$(echo "${line}" | jq -r '.error // ""')
    TIME=$(echo "${line}" | jq -r '.time // "-"')
    printf "%s  %-10s  %-8s  %-50s  %s\n" "${TIME}" "${TYPE}" "${OP}" "${PATH}" "${ERROR}"
done
