from fastapi import APIRouter, Depends, Header, HTTPException, Request

from services.secret_service import SecretService

router = APIRouter(prefix="/secrets", tags=["secrets"])


def get_secret_service(request: Request) -> SecretService:
    return SecretService(request.app.state.vault_client)


def require_api_key(x_api_key: str = Header(...)):
    return x_api_key


@router.get("/database")
async def get_database_connection(
    service: SecretService = Depends(get_secret_service),
    _: str = Depends(require_api_key),
):
    creds = service.get_database_credentials()
    return {
        "dsn": f"postgresql://{creds['username']}@{creds['host']}:{creds['port']}/{creds['name']}",
    }


@router.get("/config")
async def get_config(
    service: SecretService = Depends(get_secret_service),
    _: str = Depends(require_api_key),
):
    return service.get_app_config()


@router.post("/validate")
async def validate_secret(
    path: str,
    service: SecretService = Depends(get_secret_service),
    _: str = Depends(require_api_key),
):
    try:
        service._read_kv(path)
        return {"ok": True, "path": path}
    except Exception as exc:
        raise HTTPException(status_code=404, detail=str(exc))
