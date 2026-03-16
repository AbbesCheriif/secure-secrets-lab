import asyncio
import time
from dataclasses import dataclass, field
from typing import Optional

from services.vault_client import VaultClient
from utils.logger import get_logger

logger = get_logger(__name__)

RENEW_AT_PCT = 0.25


@dataclass
class Lease:
    lease_id: str
    ttl: int
    created_at: float = field(default_factory=time.time)
    description: str = ""

    @property
    def remaining_seconds(self) -> float:
        elapsed = time.time() - self.created_at
        return max(0.0, self.ttl - elapsed)

    @property
    def should_renew(self) -> bool:
        return self.remaining_seconds < (self.ttl * RENEW_AT_PCT)


class LeaseManager:
    def __init__(self, vault_client: VaultClient):
        self._vault = vault_client
        self._leases: dict[str, Lease] = {}
        self._task: Optional[asyncio.Task] = None

    def track(self, lease_id: str, ttl: int, description: str = "") -> None:
        self._leases[lease_id] = Lease(lease_id=lease_id, ttl=ttl, description=description)
        logger.info("lease_tracked", lease_id=lease_id, ttl=ttl, description=description)

    def start(self) -> None:
        self._task = asyncio.create_task(self._renewal_loop())

    def stop(self) -> None:
        if self._task:
            self._task.cancel()
        self._revoke_all()

    async def _renewal_loop(self) -> None:
        while True:
            await asyncio.sleep(60)
            for lease_id, lease in list(self._leases.items()):
                if lease.should_renew:
                    await self._renew(lease)

    async def _renew(self, lease: Lease) -> None:
        try:
            result = self._vault.client.sys.renew_lease(lease.lease_id)
            lease.ttl = result["lease_duration"]
            lease.created_at = time.time()
            logger.info("lease_renewed", lease_id=lease.lease_id, new_ttl=lease.ttl)
        except Exception as exc:
            logger.critical("lease_renewal_failed", lease_id=lease.lease_id, error=str(exc))
            self._leases.pop(lease.lease_id, None)

    def _revoke_all(self) -> None:
        for lease_id in list(self._leases.keys()):
            try:
                self._vault.client.sys.revoke_lease(lease_id)
                logger.info("lease_revoked_on_shutdown", lease_id=lease_id)
            except Exception as exc:
                logger.warning("lease_revoke_error", lease_id=lease_id, error=str(exc))
        self._leases.clear()

    def get_all(self) -> list[dict]:
        return [
            {
                "lease_id": l.lease_id,
                "description": l.description,
                "remaining_seconds": round(l.remaining_seconds),
                "ttl": l.ttl,
            }
            for l in self._leases.values()
        ]
