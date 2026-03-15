from fastapi import APIRouter, Depends, Header, HTTPException, Request

from services.rotation_service import RotationService

router = APIRouter(prefix="/admin", tags=["rotation"])


def get_rotation_service(request: Request) -> RotationService:
    svc = getattr(request.app.state, "rotation_service", None)
    if svc is None:
        raise HTTPException(status_code=503, detail="Rotation service not available")
    return svc


def require_api_key(x_api_key: str = Header(...)):
    return x_api_key


@router.post("/rotate/{secret_path:path}")
async def rotate_secret(
    secret_path: str,
    rotation_svc: RotationService = Depends(get_rotation_service),
    _: str = Depends(require_api_key),
):
    status = await rotation_svc.rotate(secret_path)
    if status.error:
        raise HTTPException(status_code=500, detail=status.error)
    return {
        "path": status.path,
        "new_version": status.current_version,
        "rotated_at": status.last_rotated_at,
    }


@router.get("/rotation-status")
async def rotation_status(
    rotation_svc: RotationService = Depends(get_rotation_service),
    _: str = Depends(require_api_key),
):
    return [
        {
            "path": s.path,
            "last_rotated_at": s.last_rotated_at,
            "next_rotation_at": s.next_rotation_at,
            "current_version": s.current_version,
            "error": s.error,
        }
        for s in rotation_svc.get_all_statuses()
    ]
