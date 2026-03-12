path "secret/data/database" {
  capabilities = ["create", "update"]
}

path "secret/metadata/database" {
  capabilities = ["read", "list"]
}

path "secret/data/api-keys" {
  capabilities = ["create", "update"]
}

path "secret/metadata/api-keys" {
  capabilities = ["read", "list"]
}

path "secret/data/rotation-log/*" {
  capabilities = ["create", "update"]
}

path "auth/token/lookup-self" {
  capabilities = ["read"]
}

path "auth/token/renew-self" {
  capabilities = ["update"]
}
