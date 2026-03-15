import asyncio
import time
from dataclasses import dataclass, field
from typing import Optional

from apscheduler.schedulers.asyncio import AsyncIOScheduler

from services.secret_service import SecretService
from services.vault_client import VaultClient
from utils.logger import get_logger

logger = get_logger(__name__)

ROTATION_INTERVAL_HOURS = 6
MIN_ROTATION_INTERVAL_SECONDS = 60


@dataclass
class RotationStatus:
    path: str
    last_rotated_at: Optional[float] = None
    current_version: int = 0
    next_rotation_at: Optional[float] = None
    error: Optional[str] = None


class RotationService:
    def __init__(self, vault_client: VaultClient):
        self._vault = vault_client
        self._secret_service = SecretService(vault_client)
        self._scheduler = AsyncIOScheduler()
        self._statuses: dict[str, RotationStatus] = {
            "secret/database": RotationStatus(path="secret/database"),
            "secret/api-keys": RotationStatus(path="secret/api-keys"),
        }
        self._last_rotation: dict[str, float] = {}

    def start(self) -> None:
        self._scheduler.add_job(
            self._rotation_tick,
            "interval",
            hours=ROTATION_INTERVAL_HOURS,
            id="rotation_tick",
        )
        self._scheduler.start()
        logger.info("rotation_scheduler_started", interval_hours=ROTATION_INTERVAL_HOURS)

    def stop(self) -> None:
        self._scheduler.shutdown(wait=False)

    async def _rotation_tick(self) -> None:
        for path in self._statuses:
            await self.rotate(path)

    async def rotate(self, path: str) -> RotationStatus:
        now = time.time()
        last = self._last_rotation.get(path, 0)
        if now - last < MIN_ROTATION_INTERVAL_SECONDS:
            logger.info("rotation_skipped", path=path, reason="rate_limited")
            return self._statuses.get(path, RotationStatus(path=path))

        try:
            mount, key = path.split("/", 1)
            new_value = __import__("secrets").token_hex(32)
            self._vault.client.secrets.kv.v2.patch(
                mount_point=mount,
                path=key,
                secret={"_rotated": new_value},
            )
            meta = self._vault.client.secrets.kv.v2.read_secret_metadata(
                mount_point=mount, path=key
            )
            version = meta["data"]["current_version"]
            self._last_rotation[path] = now
            status = RotationStatus(
                path=path,
                last_rotated_at=now,
                current_version=version,
                next_rotation_at=now + ROTATION_INTERVAL_HOURS * 3600,
            )
            self._statuses[path] = status
            logger.info("secret_rotated", path=path, new_version=version)
        except Exception as exc:
            status = self._statuses.get(path, RotationStatus(path=path))
            status.error = str(exc)
            logger.error("rotation_failed", path=path, error=str(exc))

        return self._statuses[path]

    def get_all_statuses(self) -> list[RotationStatus]:
        return list(self._statuses.values())
