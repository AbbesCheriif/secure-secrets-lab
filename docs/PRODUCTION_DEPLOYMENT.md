# Production Deployment Guide

## Prerequisites

- Kubernetes 1.28+ or Docker Swarm
- HSM (Hardware Security Module) for auto-unseal
- Internal CA or Let's Encrypt for TLS certificates
- Dedicated network segment for Vault cluster

## Vault High Availability (Raft)

```hcl
storage "raft" {
  path    = "/vault/data"
  node_id = "vault-node-1"

  retry_join {
    leader_api_addr = "https://vault-node-2:8200"
  }
  retry_join {
    leader_api_addr = "https://vault-node-3:8200"
  }
}
```

Run a minimum of 3 nodes for quorum. 5 nodes for higher resilience.

## Auto-Unseal with AWS KMS

```hcl
seal "awskms" {
  region     = "eu-west-1"
  kms_key_id = "arn:aws:kms:eu-west-1:123456789:key/abc-def"
}
```

Eliminates manual unseal. Vault unseals automatically on restart.

## TLS with Internal CA

Replace self-signed certificates with certificates from your internal CA or cert-manager.

```bash
certbot certonly --dns-route53 -d vault.internal.company.com
```

## Network Policy (Kubernetes)

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: vault-allow
spec:
  podSelector:
    matchLabels:
      app: vault
  ingress:
    - from:
        - podSelector:
            matchLabels:
              vault-client: "true"
      ports:
        - port: 8200
```

## Backup and Recovery

Vault Raft snapshots:
```bash
vault operator raft snapshot save vault-backup-$(date +%Y%m%d).snap
```

Schedule daily snapshots to an encrypted S3 bucket. Test restore quarterly.

## Monitoring Checklist

- [ ] VaultSealed alert wired to PagerDuty
- [ ] VaultAuthFailureRate alert → Slack #security-alerts
- [ ] Audit log shipped to SIEM (Splunk/Elastic)
- [ ] Grafana dashboards on NOC screen
- [ ] Snapshot job confirmed in cron/cronjob
