from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from prometheus_fastapi_instrumentator import Instrumentator

from routers import health, secrets, rotation
from services.vault_client import VaultClient
from middleware.logging_middleware import LoggingMiddleware
from middleware.tracing_middleware import TracingMiddleware
from utils.logger import get_logger

logger = get_logger(__name__)
vault_client: VaultClient | None = None


@asynccontextmanager
async def lifespan(app: FastAPI):
    global vault_client
    vault_client = VaultClient()
    vault_client.authenticate()
    app.state.vault_client = vault_client
    logger.info("vault_authenticated", status="connected")

    yield

    if vault_client:
        vault_client.revoke_all_leases()
    logger.info("shutdown", status="leases_revoked")


app = FastAPI(
    title="Secure Secrets Lab",
    version="1.0.0",
    lifespan=lifespan,
    docs_url="/docs" if True else None,
)

app.add_middleware(TracingMiddleware)
app.add_middleware(LoggingMiddleware)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:3000"],
    allow_methods=["GET", "POST"],
    allow_headers=["X-API-Key", "X-Request-ID"],
)

app.include_router(health.router)
app.include_router(secrets.router)
app.include_router(rotation.router)

Instrumentator().instrument(app).expose(app, endpoint="/metrics")
