import asyncio
import time
from typing import Optional

from sqlalchemy import create_engine, text
from sqlalchemy.engine import Engine
from sqlalchemy.exc import OperationalError

from config import settings
from services.vault_client import VaultClient
from utils.logger import get_logger

logger = get_logger(__name__)

_RENEW_AT_PCT = 0.25


class DatabaseService:
    def __init__(self, vault_client: VaultClient):
        self._vault = vault_client
        self._engine: Optional[Engine] = None
        self._lease_id: Optional[str] = None
        self._lease_ttl: int = 0
        self._lease_created_at: float = 0.0

    def _request_credentials(self) -> tuple[str, str, str]:
        response = self._vault.client.secrets.database.generate_credentials(name="app-role")
        self._lease_id = response["lease_id"]
        self._lease_ttl = response["lease_duration"]
        self._lease_created_at = time.time()
        self._vault.register_lease(self._lease_id)
        return response["data"]["username"], response["data"]["password"], self._lease_id

    def get_engine(self) -> Engine:
        if self._engine is None:
            self._engine = self._create_engine()
        elif self._should_renew():
            self._renew_lease()
        return self._engine

    def _create_engine(self) -> Engine:
        username, password, _ = self._request_credentials()
        dsn = (
            f"postgresql+psycopg2://{username}:{password}"
            f"@{settings.postgres_host}:{settings.postgres_port}/{settings.postgres_db}"
        )
        logger.info("db_engine_created", username=username)
        return create_engine(dsn, pool_size=5, max_overflow=0, pool_pre_ping=True)

    def _should_renew(self) -> bool:
        elapsed = time.time() - self._lease_created_at
        return elapsed > (self._lease_ttl * (1 - _RENEW_AT_PCT))

    def _renew_lease(self) -> None:
        if not self._lease_id:
            return
        try:
            result = self._vault.client.sys.renew_lease(self._lease_id)
            self._lease_ttl = result["lease_duration"]
            self._lease_created_at = time.time()
            logger.info("db_lease_renewed", lease_id=self._lease_id)
        except Exception as exc:
            logger.warning("db_lease_renewal_failed", error=str(exc))
            self._engine = self._create_engine()

    def health_check(self) -> bool:
        try:
            with self.get_engine().connect() as conn:
                conn.execute(text("SELECT 1"))
            return True
        except OperationalError as exc:
            logger.warning("db_health_check_failed", error=str(exc))
            self._engine = self._create_engine()
            return False
