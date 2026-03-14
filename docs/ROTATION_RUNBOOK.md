# Secret Rotation Runbook

## Manual KV Secret Rotation

```bash
make rotate SECRET=secret/database FIELD=password
```

Steps performed:
1. Read current version number
2. Generate new value with `openssl rand`
3. Write with `vault kv patch` (preserves other fields)
4. Verify version incremented to N+1
5. Confirm old version N is still readable for rollback

## API Key Zero-Downtime Rotation

```bash
./vault/scripts/rotate-api-key.sh stripe_api
```

Steps:
1. Verify app health
2. Write new key to staging path (`secret/api-keys/<name>-new`)
3. Verify app still healthy during dual-write
4. Promote new key to primary path
5. Verify app healthy with new key active
6. Remove staging path
7. Write audit log entry to `secret/rotation-log/<name>`

## Rollback Procedure

If rotation causes app failures:

```bash
./vault/scripts/rollback-secret.sh secret/database 3
```

This reads version 3 and writes it as the new current version.

## Escalation

If rollback fails or the app is still degraded after rollback:
1. Revoke all tokens for the affected service: `vault token revoke -accessor <accessor>`
2. Restart the service container to force re-authentication
3. Check Vault audit log for the specific lease that caused the failure

## Rotation Schedule

| Secret | Frequency | Method |
|--------|-----------|--------|
| `secret/database/password` | 6 hours | Automated (RotationService) |
| `secret/api-keys/*` | 24 hours | Automated (RotationService) |
| AppRole secret-id | On-demand | `rotate-secret-id.sh` |
| Transit key | 30 days | `vault write transit/keys/app-encryption-key/rotate` |
