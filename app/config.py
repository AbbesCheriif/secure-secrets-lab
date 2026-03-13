from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    vault_addr: str
    vault_role_id: str
    vault_secret_id_path: str = "/vault/secrets/secret-id"
    vault_cacert: str = ""

    app_env: str = "production"
    app_port: int = 8000

    postgres_host: str = "postgres"
    postgres_port: int = 5432
    postgres_db: str = "appdb"

    class Config:
        env_file = None


settings = Settings()
