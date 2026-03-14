import base64

from services.vault_client import VaultClient
from utils.logger import get_logger

logger = get_logger(__name__)

KEY_NAME = "app-encryption-key"


class EncryptionService:
    def __init__(self, vault_client: VaultClient):
        self._vault = vault_client

    def encrypt(self, plaintext: str) -> str:
        encoded = base64.b64encode(plaintext.encode()).decode()
        response = self._vault.client.secrets.transit.encrypt_data(
            name=KEY_NAME,
            plaintext=encoded,
        )
        logger.info("data_encrypted", key=KEY_NAME)
        return response["data"]["ciphertext"]

    def decrypt(self, ciphertext: str) -> str:
        response = self._vault.client.secrets.transit.decrypt_data(
            name=KEY_NAME,
            ciphertext=ciphertext,
        )
        encoded = response["data"]["plaintext"]
        logger.info("data_decrypted", key=KEY_NAME)
        return base64.b64decode(encoded).decode()

    def rotate_key(self) -> None:
        self._vault.client.secrets.transit.rotate_key(name=KEY_NAME)
        logger.info("transit_key_rotated", key=KEY_NAME)
