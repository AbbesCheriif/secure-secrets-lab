# secure-secrets-lab

Production-grade secrets management platform built on **HashiCorp Vault** with Zero-Trust principles.

## Tech Stack

| Component | Technology |
|-----------|------------|
| Secrets Engine | HashiCorp Vault 1.17 |
| Application | FastAPI (Python 3.12) |
| Database | PostgreSQL 16 |
| Monitoring | Prometheus + Grafana |
| Container Runtime | Docker Compose |
| CI/CD | GitHub Actions |

## Security Controls

- AppRole machine authentication with single-use secret IDs
- Dynamic database credentials (unique per instance, auto-expiring)
- Vault Transit encryption-as-a-service (app never touches key material)
- Response-wrapping for all secret deliveries
- Automated secret rotation with zero-downtime strategy
- Structured logging with secret value redaction
- TLS 1.3 between all components
- Container hardening: read-only filesystem, no-new-privileges, resource limits

## Quick Start

```bash
make up        # start all services
make init      # initialise Vault, seed secrets
make test      # run integration tests
make status    # show Vault status and active leases
```

## Documentation

- [Architecture Overview](docs/ARCHITECTURE.md)
- [Security Model](docs/SECURITY_MODEL.md)
- [Threat Model](docs/THREAT_MODEL.md)
- [Rotation Runbook](docs/ROTATION_RUNBOOK.md)
- [Production Deployment](docs/PRODUCTION_DEPLOYMENT.md)
- [Contributing](CONTRIBUTING.md)
- [Security Policy](SECURITY.md)

## Prerequisites

- Docker 24+ and Docker Compose v2
- GNU Make
- OpenSSL (for certificate generation)
