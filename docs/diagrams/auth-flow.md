# AppRole Authentication Flow

```mermaid
sequenceDiagram
    participant Ops as Operator
    participant Vault
    participant Agent as Vault Agent
    participant App as FastAPI App

    Ops->>Vault: vault write -wrap-ttl=120s -f auth/approle/role/fastapi-app/secret-id
    Vault-->>Ops: wrapping_token (single-use, 120s TTL)
    Ops->>Agent: deliver wrapping_token (secure channel)

    Agent->>Vault: vault unwrap wrapping_token
    Vault-->>Agent: secret_id (one-time use)

    Agent->>Vault: vault write auth/approle/login role_id=... secret_id=...
    Vault-->>Agent: client_token (TTL=1h, policy=app-policy)

    Agent->>Agent: write token to /vault/secrets/token (mode 0400)

    App->>App: read /vault/secrets/token
    App->>Vault: vault kv get secret/database (with token)
    Vault-->>App: database credentials

    loop Every 30min before expiry
        Agent->>Vault: vault token renew-self
        Vault-->>Agent: renewed token (new TTL)
    end
```
