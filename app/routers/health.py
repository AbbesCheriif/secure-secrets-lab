from fastapi import APIRouter, Request

router = APIRouter(tags=["health"])


@router.get("/health")
async def health(request: Request):
    vault_client = request.app.state.vault_client
    authenticated = vault_client.is_authenticated

    try:
        token_info = vault_client.client.auth.token.lookup_self()
        ttl = token_info["data"]["ttl"]
    except Exception:
        ttl = 0
        authenticated = False

    return {
        "status": "ok" if authenticated else "degraded",
        "vault": {
            "connected": authenticated,
            "token_ttl_seconds": ttl,
        },
    }
