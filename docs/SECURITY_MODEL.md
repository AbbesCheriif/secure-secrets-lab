# Security Model

## Trust Boundaries

| Boundary | Control |
|----------|---------|
| Client → App | TLS, X-API-Key header |
| App → Vault | AppRole token (via Vault Agent), TLS 1.3 |
| App → PostgreSQL | Dynamic credentials, TLS |
| Vault Agent → Vault | AppRole login, response-wrapping |
| Operator → Vault | Short-lived token with use-limit, TLS |

## Threat Actors

| Actor | Assumed Capability |
|-------|--------------------|
| External attacker | Network access, credential theft attempts |
| Compromised app container | Code execution within container |
| Malicious insider | Access to git repository, deployment system |
| Stolen developer laptop | Access to local files, running processes |

## Controls Per Component

### Vault
- Raft storage with encryption at rest
- Audit logging to two independent backends
- Token TTLs enforce re-authentication
- Response-wrapping prevents MITM on secret delivery
- TLS 1.3 on all listeners (production)

### FastAPI Application
- Non-root container user (uid 1001)
- Read-only container filesystem
- no-new-privileges security context
- Secret values never logged (SecretFilter)
- No secret storage in env vars or class attributes
- Lease revocation on graceful shutdown

### PostgreSQL
- Dynamic credentials (no static password)
- Vault manages all credential lifecycle
- Network isolation (secrets_net, no public port)

### Docker Compose
- Internal-only network by default
- Resource limits (mem, swap, pids)
- cap_drop: ALL on all services
- no-new-privileges on all services

## Least Privilege Matrix

| Component | Can Read | Can Write | Cannot |
|-----------|----------|-----------|--------|
| App (app-policy) | secret/database, secret/api-keys, app-secrets/* | renew-self | list secrets, write secrets, access sys/ |
| Vault Agent | auth/approle/login | token sink | read any secrets directly |
| Rotation service (rotation-policy) | metadata of rotated paths | secret/database, secret/api-keys | read all secrets, access database engine |
| Monitoring (readonly-policy) | secret/data/* | — | write anything, access auth/ |
