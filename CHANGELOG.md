# Changelog

## [1.0.0] - 2026-05-30

### Security Controls Added
- AppRole machine authentication with single-use secret IDs and response-wrapping
- Dynamic PostgreSQL credentials via Vault database secrets engine
- Vault Transit encryption-as-a-service (application never touches key material)
- Automated secret rotation every 6 hours with zero-downtime dual-write strategy
- Vault audit logging to two independent backends (fail-closed)
- Structured logging with automatic secret value redaction
- TLS 1.3 configuration for all Vault listeners

### Features
- FastAPI application with Vault Agent sidecar for token auto-renewal
- Lease manager with automatic renewal at 25% TTL remaining
- Rotation service with APScheduler background tasks
- Policy validation test suite (PASS/FAIL matrix)
- Prometheus metrics and Grafana dashboards
- Audit log parser and report generator
- Request correlation IDs across app and Vault audit log

### Infrastructure
- Docker Compose with hardened security contexts (no-new-privileges, cap_drop, read_only)
- Resource limits on all containers (mem, swap, pids)
- Internal-only Docker bridge network
- Makefile for developer workflow automation

### CI/CD
- GitHub Actions: gitleaks secret scan, bandit static analysis, trivy image scan
- Integration tests against real Vault instance in CI
- CODEOWNERS enforcement for vault/policies/ and vault_client.py
- Release workflow with automated changelog and trivy gate

### Documentation
- Architecture diagrams (Mermaid)
- Threat model (STRIDE analysis)
- Security model with trust boundary matrix
- Rotation runbook with step-by-step procedures
- Production deployment guide (HA Raft, auto-unseal, network policy)
