import pytest

from services.secret_service import SecretService


def test_get_database_credentials(mock_vault_client):
    svc = SecretService(mock_vault_client)
    creds = svc.get_database_credentials()

    assert "host" in creds
    assert "port" in creds
    assert "username" in creds
    assert "password" in creds
    assert "name" in creds


def test_get_database_credentials_no_raw_password_in_repr(mock_vault_client):
    svc = SecretService(mock_vault_client)
    creds = svc.get_database_credentials()
    svc_repr = repr(svc)
    assert "test_password" not in svc_repr


def test_get_api_key_returns_correct_key(mock_vault_client):
    mock_vault_client.client.secrets.kv.v2.read_secret_version.return_value = {
        "data": {"data": {"stripe_api": "sk_test_abc123", "weather_api": "weather_xyz"}, "metadata": {"version": 1}}
    }
    svc = SecretService(mock_vault_client)
    key = svc.get_api_key("stripe_api")
    assert key == "sk_test_abc123"


def test_get_api_key_missing_raises(mock_vault_client):
    mock_vault_client.client.secrets.kv.v2.read_secret_version.return_value = {
        "data": {"data": {}, "metadata": {"version": 1}}
    }
    svc = SecretService(mock_vault_client)
    with pytest.raises(KeyError):
        svc.get_api_key("nonexistent_key")


def test_get_app_config_excludes_jwt_secret(mock_vault_client):
    mock_vault_client.client.secrets.kv.v2.read_secret_version.return_value = {
        "data": {"data": {"debug": "false", "jwt_secret": "super_secret", "log_level": "info"}, "metadata": {"version": 1}}
    }
    svc = SecretService(mock_vault_client)
    config = svc.get_app_config()
    assert "jwt_secret" not in config
    assert "debug" in config
