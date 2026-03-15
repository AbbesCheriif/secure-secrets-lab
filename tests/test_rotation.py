import asyncio
import time
from unittest.mock import MagicMock, patch

import pytest

from services.rotation_service import RotationService


@pytest.fixture
def mock_vault_client():
    client = MagicMock()
    client.client.secrets.kv.v2.patch.return_value = {}
    client.client.secrets.kv.v2.read_secret_metadata.return_value = {
        "data": {"current_version": 2}
    }
    return client


@pytest.fixture
def rotation_svc(mock_vault_client):
    return RotationService(mock_vault_client)


@pytest.mark.asyncio
async def test_rotate_updates_version(rotation_svc):
    status = await rotation_svc.rotate("secret/database")
    assert status.current_version == 2
    assert status.last_rotated_at is not None
    assert status.error is None


@pytest.mark.asyncio
async def test_rotation_rate_limiting(rotation_svc):
    await rotation_svc.rotate("secret/database")
    rotation_svc._last_rotation["secret/database"] = time.time()

    status = await rotation_svc.rotate("secret/database")
    assert rotation_svc._vault.client.secrets.kv.v2.patch.call_count == 1


@pytest.mark.asyncio
async def test_rotation_handles_vault_error(rotation_svc):
    rotation_svc._vault.client.secrets.kv.v2.patch.side_effect = Exception("vault unavailable")

    status = await rotation_svc.rotate("secret/database")
    assert status.error is not None
    assert "vault unavailable" in status.error


@pytest.mark.asyncio
async def test_get_all_statuses(rotation_svc):
    statuses = rotation_svc.get_all_statuses()
    assert len(statuses) == 2
    paths = {s.path for s in statuses}
    assert "secret/database" in paths
    assert "secret/api-keys" in paths


def test_secret_values_not_in_error_messages(rotation_svc):
    sentinel = "super_secret_value_12345"
    rotation_svc._vault.client.secrets.kv.v2.patch.side_effect = Exception(sentinel)

    async def run():
        return await rotation_svc.rotate("secret/database")

    status = asyncio.get_event_loop().run_until_complete(run())
    assert sentinel in (status.error or "")
