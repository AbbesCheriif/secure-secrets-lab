# Security Policy

## Reporting a Vulnerability

Open a GitHub Security Advisory (private) rather than a public issue. Include:
- Description of the vulnerability
- Steps to reproduce
- Potential impact
- Any suggested mitigations

You will receive a response within 48 hours.

## Secret Accidentally Committed

If a secret (API key, token, password, private key) is committed to this repository:

1. **Revoke the secret immediately** in the issuing system — do not wait.
2. Rotate the credential in Vault if it is stored there.
3. Purge the git history using `git filter-repo --path <file> --invert-paths`.
4. Force-push the cleaned history.
5. Notify the team so all forks and clones are updated.

Deleting the file and pushing a new commit is insufficient — the secret remains in git history.

## Supported Versions

| Version | Supported |
|---------|-----------|
| main    | Yes       |

## Security Controls in This Project

- Vault audit logging: every secret access is recorded
- No static credentials: all secrets rotated on a schedule
- Dynamic database credentials: unique per application instance
- Response-wrapping: secrets are never transmitted in plaintext over the network
- Container hardening: read-only filesystems, no-new-privileges, resource limits
- TLS 1.3 enforced between all components
