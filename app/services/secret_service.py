from services.vault_client import VaultClient
from utils.logger import get_logger

logger = get_logger(__name__)


class SecretService:
    def __init__(self, vault_client: VaultClient):
        self._vault = vault_client

    def get_database_credentials(self) -> dict:
        data = self._read_kv("secret/database")
        logger.info("secret_accessed", path="secret/database")
        return {
            "host": data["host"],
            "port": data["port"],
            "name": data["name"],
            "username": data["username"],
            "password": data["password"],
        }

    def get_api_key(self, name: str) -> str:
        data = self._read_kv("secret/api-keys")
        if name not in data:
            raise KeyError(f"API key '{name}' not found")
        logger.info("secret_accessed", path="secret/api-keys", key=name)
        return data[name]

    def get_app_config(self) -> dict:
        data = self._read_kv("app-secrets/config")
        logger.info("secret_accessed", path="app-secrets/config")
        return {k: v for k, v in data.items() if k != "jwt_secret"}

    def get_redis_config(self) -> dict:
        data = self._read_kv("app-secrets/redis")
        logger.info("secret_accessed", path="app-secrets/redis")
        return {"host": data["host"], "port": data["port"]}

    def _read_kv(self, path: str) -> dict:
        mount, *key_parts = path.split("/", 1)
        key = key_parts[0]
        response = self._vault.client.secrets.kv.v2.read_secret_version(
            mount_point=mount,
            path=key,
            raise_on_deleted_version=True,
        )
        return response["data"]["data"]
