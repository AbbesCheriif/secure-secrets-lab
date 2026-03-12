path "secret/data/database" {
  capabilities = ["read"]
}

path "secret/data/api-keys" {
  capabilities = ["read"]
}

path "app-secrets/data/*" {
  capabilities = ["read"]
}

path "database/creds/app-role" {
  capabilities = ["read"]
}

path "transit/encrypt/app-encryption-key" {
  capabilities = ["update"]
}

path "transit/decrypt/app-encryption-key" {
  capabilities = ["update"]
}

path "sys/leases/renew" {
  capabilities = ["update"]
}

path "auth/token/renew-self" {
  capabilities = ["update"]
}

path "auth/token/lookup-self" {
  capabilities = ["read"]
}
