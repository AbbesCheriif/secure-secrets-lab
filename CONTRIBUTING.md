# Contributing

## Branch Naming

```
feat/short-description
fix/short-description
chore/short-description
docs/short-description
```

## Commit Convention

Follow [Conventional Commits](docs/COMMIT_CONVENTION.md). Every commit message must have a type prefix.

## PR Checklist

- [ ] No secrets committed (run `make gitleaks` before opening PR)
- [ ] Tests pass (`make test`)
- [ ] Security scan clean (`make security-scan`)
- [ ] Documentation updated if behaviour changed

## Never Commit

The following must never appear in any commit:

- `.env` files or any file with actual secret values
- `*.token` files
- Files matching `*unseal*` or `root_token`
- Private keys (`.key`, `.pem`)
- Vault init output (`vault/init/`)
- Audit logs (`audit/`, `*.log`)

If you accidentally commit a secret, follow the [Secret Leak Response runbook](docs/runbooks/SECRET_LEAK_RESPONSE.md).

## Code Standards

- Python: PEP 8, type hints on all function signatures
- Shell: `set -euo pipefail` at the top of every script
- No hardcoded values — all configuration from environment or Vault
- No debug prints left in production code paths

## Security Reviews

Changes to `vault/policies/` require review from a team member with the `security-team` role (enforced by CODEOWNERS).
Changes to `app/services/vault_client.py` require review from `platform-team`.
