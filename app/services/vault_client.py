import time
from pathlib import Path

import hvac
from hvac.exceptions import VaultError

from config import settings
from utils.logger import get_logger

logger = get_logger(__name__)

RENEW_THRESHOLD_SECONDS = 1800


class VaultAuthError(Exception):
    pass


class VaultClient:
    def __init__(self):
        self._client = hvac.Client(
            url=settings.vault_addr,
            verify=settings.vault_cacert or False,
        )
        self._token_ttl: int = 0
        self._token_created_at: float = 0.0
        self._lease_ids: list[str] = []

    def authenticate(self) -> None:
        role_id = settings.vault_role_id
        secret_id = self._read_secret_id()

        try:
            result = self._client.auth.approle.login(
                role_id=role_id,
                secret_id=secret_id,
            )
            self._token_ttl = result["auth"]["lease_duration"]
            self._token_created_at = time.time()
            logger.info("vault_authenticated", ttl=self._token_ttl)
        except VaultError as exc:
            raise VaultAuthError(f"AppRole authentication failed: {exc}") from exc

    def _read_secret_id(self) -> str:
        path = Path(settings.vault_secret_id_path)
        if not path.exists():
            raise VaultAuthError(f"Secret ID file not found: {path}")
        content = path.read_text().strip()
        if content.startswith("hvs."):
            unwrapped = self._client.sys.unwrap(content)
            return unwrapped["data"]["secret_id"]
        return content

    @property
    def is_authenticated(self) -> bool:
        try:
            return self._client.is_authenticated()
        except Exception:
            return False

    def renew_if_needed(self) -> None:
        elapsed = time.time() - self._token_created_at
        if elapsed > (self._token_ttl - RENEW_THRESHOLD_SECONDS):
            try:
                result = self._client.auth.token.renew_self()
                self._token_ttl = result["auth"]["lease_duration"]
                self._token_created_at = time.time()
                logger.info("token_renewed", new_ttl=self._token_ttl)
            except VaultError:
                logger.warning("token_renewal_failed_reauthenticating")
                self.authenticate()

    @property
    def client(self) -> hvac.Client:
        self.renew_if_needed()
        return self._client

    def register_lease(self, lease_id: str) -> None:
        self._lease_ids.append(lease_id)

    def revoke_all_leases(self) -> None:
        for lease_id in self._lease_ids:
            try:
                self._client.sys.revoke_lease(lease_id)
                logger.info("lease_revoked", lease_id=lease_id)
            except Exception as exc:
                logger.warning("lease_revoke_failed", lease_id=lease_id, error=str(exc))
        self._lease_ids.clear()
