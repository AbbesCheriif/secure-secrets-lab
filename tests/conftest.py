import os
from unittest.mock import MagicMock

import pytest


@pytest.fixture(scope="session")
def vault_addr():
    return os.getenv("VAULT_ADDR", "http://vault:8200")


@pytest.fixture
def mock_vault_client():
    client = MagicMock()
    client.is_authenticated = True
    client.client.auth.token.lookup_self.return_value = {"data": {"ttl": 3600}}
    client.client.secrets.kv.v2.read_secret_version.return_value = {
        "data": {
            "data": {
                "username": "app_user",
                "password": "test_password",
                "host": "postgres",
                "port": "5432",
                "name": "appdb",
            },
            "metadata": {"version": 1},
        }
    }
    client.client.secrets.kv.v2.read_secret_metadata.return_value = {
        "data": {"current_version": 1, "versions": {"1": {"created_time": "2026-01-01T00:00:00Z"}}}
    }
    return client
