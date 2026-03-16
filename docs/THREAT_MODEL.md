# Threat Model (STRIDE)

## Spoofing

| Threat | Control |
|--------|---------|
| Attacker impersonates app to Vault | AppRole secret_id is single-use; response-wrapping detects interception |
| Attacker replays a captured token | Token TTL=1h; renew-self requires valid token |
| Rogue container spoofs Vault | TLS with CA validation; Vault cert has explicit SAN |

## Tampering

| Threat | Control |
|--------|---------|
| Attacker modifies secret in Vault | Vault audit log records all writes; KV v2 versioning allows detection |
| Attacker modifies Vault config | Admin policy requires sudo capability; git-tracked HCL for review |
| Container filesystem modified | read_only: true; only /tmp writable |

## Repudiation

| Threat | Control |
|--------|---------|
| User denies accessing a secret | Vault audit log records every read with token accessor |
| Service denies rotation event | rotation-log KV path records timestamp and actor |

## Information Disclosure

| Threat | Control |
|--------|---------|
| Secret value in application log | SecretFilter redacts fields matching secret/password/token/key |
| Secret in Docker env var | Secrets delivered via file (/vault/secrets/); no ENV with secret values |
| Secret in git history | .gitignore excludes .env, *.token, vault/init/; gitleaks in CI |
| Secret in response body | Endpoints return assembled values (DSN), not raw credentials |

## Denial of Service

| Threat | Control |
|--------|---------|
| Memory exhaustion | mem_limit + memswap_limit per container |
| Fork bomb | pids_limit: 100 per container |
| Vault flood | Prometheus VaultHighLeaseCount alert; rate limits via token use-limit |

## Elevation of Privilege

| Threat | Control |
|--------|---------|
| Container escape via setuid | no-new-privileges: true; cap_drop: ALL |
| App reads other services' secrets | app-policy lists exact paths; no wildcards |
| Rotation service reads all secrets | rotation-policy grants write only; no read-all |
