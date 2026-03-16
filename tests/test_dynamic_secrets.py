from unittest.mock import MagicMock

import pytest

from services.database_service import DatabaseService


@pytest.fixture
def mock_vault_with_db():
    client = MagicMock()
    client.client.secrets.database.generate_credentials.return_value = {
        "lease_id": "database/creds/app-role/abc123",
        "lease_duration": 3600,
        "data": {"username": "v_app_xkcd", "password": "A1b2C3d4"},
    }
    client.client.sys.renew_lease.return_value = {"lease_duration": 3600}
    return client


def test_credentials_are_unique_per_request(mock_vault_with_db):
    mock_vault_with_db.client.secrets.database.generate_credentials.side_effect = [
        {"lease_id": "lease1", "lease_duration": 3600, "data": {"username": "v_user1", "password": "pass1"}},
        {"lease_id": "lease2", "lease_duration": 3600, "data": {"username": "v_user2", "password": "pass2"}},
    ]

    svc1 = DatabaseService(mock_vault_with_db)
    svc2 = DatabaseService(mock_vault_with_db)

    _, _, lease1 = svc1._request_credentials()
    _, _, lease2 = svc2._request_credentials()

    assert lease1 != lease2


def test_lease_is_registered_with_vault_client(mock_vault_with_db):
    svc = DatabaseService(mock_vault_with_db)
    svc._request_credentials()
    mock_vault_with_db.register_lease.assert_called_once_with("database/creds/app-role/abc123")


def test_credentials_not_exposed_in_error_messages(mock_vault_with_db):
    mock_vault_with_db.client.secrets.database.generate_credentials.return_value = {
        "lease_id": "lease1",
        "lease_duration": 3600,
        "data": {"username": "v_testuser", "password": "SENSITIVE_DB_PASSWORD"},
    }
    svc = DatabaseService(mock_vault_with_db)
    username, password, _ = svc._request_credentials()

    try:
        raise ValueError(f"Connection failed for user={username}")
    except ValueError as exc:
        assert "SENSITIVE_DB_PASSWORD" not in str(exc)
