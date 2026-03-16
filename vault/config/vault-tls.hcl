storage "raft" {
  path    = "/vault/data"
  node_id = "vault-node-1"
}

listener "tcp" {
  address            = "0.0.0.0:8200"
  tls_cert_file      = "/vault/tls/vault.crt"
  tls_key_file       = "/vault/tls/vault.key"
  tls_client_ca_file = "/vault/tls/vault-ca.crt"
  tls_min_version    = "tls13"
}

api_addr     = "https://vault:8200"
cluster_addr = "https://vault:8201"

ui = true

default_lease_ttl = "1h"
max_lease_ttl     = "24h"

disable_mlock = false

telemetry {
  prometheus_retention_time = "30s"
  disable_hostname          = true
}
