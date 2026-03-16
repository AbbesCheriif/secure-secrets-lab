from unittest.mock import MagicMock, patch

import pytest
from hvac.exceptions import VaultError

from services.vault_client import VaultAuthError, VaultClient


def test_authenticate_success(tmp_path):
    secret_id_file = tmp_path / "secret-id"
    secret_id_file.write_text("test-secret-id")

    with patch("services.vault_client.settings") as mock_settings:
        mock_settings.vault_addr = "http://vault:8200"
        mock_settings.vault_cacert = ""
        mock_settings.vault_role_id = "test-role-id"
        mock_settings.vault_secret_id_path = str(secret_id_file)

        with patch("hvac.Client") as mock_hvac:
            mock_client = MagicMock()
            mock_hvac.return_value = mock_client
            mock_client.auth.approle.login.return_value = {
                "auth": {"lease_duration": 3600, "client_token": "hvs.test"}
            }

            vc = VaultClient()
            vc.authenticate()

            mock_client.auth.approle.login.assert_called_once_with(
                role_id="test-role-id",
                secret_id="test-secret-id",
            )


def test_authenticate_missing_secret_id_file(tmp_path):
    with patch("services.vault_client.settings") as mock_settings:
        mock_settings.vault_addr = "http://vault:8200"
        mock_settings.vault_cacert = ""
        mock_settings.vault_role_id = "test-role-id"
        mock_settings.vault_secret_id_path = str(tmp_path / "nonexistent")

        vc = VaultClient()
        with pytest.raises(VaultAuthError, match="Secret ID file not found"):
            vc.authenticate()


def test_authenticate_vault_error(tmp_path):
    secret_id_file = tmp_path / "secret-id"
    secret_id_file.write_text("bad-secret-id")

    with patch("services.vault_client.settings") as mock_settings:
        mock_settings.vault_addr = "http://vault:8200"
        mock_settings.vault_cacert = ""
        mock_settings.vault_role_id = "bad-role-id"
        mock_settings.vault_secret_id_path = str(secret_id_file)

        with patch("hvac.Client") as mock_hvac:
            mock_client = MagicMock()
            mock_hvac.return_value = mock_client
            mock_client.auth.approle.login.side_effect = VaultError("permission denied")

            vc = VaultClient()
            with pytest.raises(VaultAuthError):
                vc.authenticate()


def test_secret_values_not_exposed_in_exceptions(tmp_path):
    secret_id_file = tmp_path / "secret-id"
    sentinel = "SENSITIVE_SECRET_ID_VALUE"
    secret_id_file.write_text(sentinel)

    with patch("services.vault_client.settings") as mock_settings:
        mock_settings.vault_addr = "http://vault:8200"
        mock_settings.vault_cacert = ""
        mock_settings.vault_role_id = "role"
        mock_settings.vault_secret_id_path = str(secret_id_file)

        with patch("hvac.Client") as mock_hvac:
            mock_client = MagicMock()
            mock_hvac.return_value = mock_client
            mock_client.auth.approle.login.side_effect = VaultError("permission denied")

            vc = VaultClient()
            try:
                vc.authenticate()
            except VaultAuthError as exc:
                assert sentinel not in str(exc)
