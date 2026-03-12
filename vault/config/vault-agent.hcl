vault {
  address = "http://vault:8200"
}

auto_auth {
  method "approle" {
    mount_path = "auth/approle"
    config = {
      role_id_file_path   = "/vault/config/role-id"
      secret_id_file_path = "/vault/secrets/secret-id"
      remove_secret_id_file_after_reading = true
    }
  }

  sink "file" {
    config = {
      path = "/vault/secrets/token"
      mode = 0400
    }
  }
}

template {
  source      = "/vault/config/vault-agent-template.hcl"
  destination = "/vault/secrets/db.env"
  perms       = 0400
}
