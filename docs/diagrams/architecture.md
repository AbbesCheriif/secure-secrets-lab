# Architecture Diagram

```mermaid
graph TB
    Client([Client]) -->|HTTPS| App[FastAPI :8000]
    App -->|AppRole auth| Vault[HashiCorp Vault :8200]
    App -->|Dynamic creds| PG[(PostgreSQL :5432)]
    App -->|Transit encrypt| Vault
    VaultAgent[Vault Agent] -->|AppRole login| Vault
    VaultAgent -->|Token file| SharedFS[(tmpfs /vault/secrets)]
    App -->|Read token| SharedFS
    Vault -->|Dynamic creds| PG
    Prom[Prometheus :9090] -->|Scrape metrics| Vault
    Prom -->|Scrape metrics| App
    Grafana[Grafana :3000] -->|Query| Prom

    subgraph secrets_net [Docker network: secrets_net]
        Vault
        VaultAgent
        App
        PG
        Prom
        Grafana
    end
```

## Security Boundaries

- All traffic within `secrets_net` — no external exposure by default
- App ↔ Vault: authenticated via AppRole token (renewed by Vault Agent)
- App ↔ PostgreSQL: dynamic credentials (TTL=1h, unique per instance)
- All secrets in transit: TLS 1.3 (production config)
- Vault audit log: every API call recorded to two independent backends
