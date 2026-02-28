import uuid
from typing import Any

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.models.tile import Tile
from app.schemas.tile import TileResponse

router = APIRouter(tags=["tiles"])


def _ok(data: Any) -> dict:
    return {"success": True, "data": data, "error": None, "error_code": None}


def _err(message: str, code: str, status_code: int = 400) -> HTTPException:
    return HTTPException(
        status_code=status_code,
        detail={"success": False, "data": None, "error": message, "error_code": code},
    )


@router.get("/projects/{project_id}/tiles")
async def list_tiles(project_id: uuid.UUID, db: AsyncSession = Depends(get_db)) -> dict:
    result = await db.execute(
        select(Tile).where(Tile.project_id == project_id).order_by(Tile.position)
    )
    tiles = result.scalars().all()
    return _ok([TileResponse.model_validate(t).model_dump() for t in tiles])


@router.get("/tiles/{tile_id}")
async def get_tile(tile_id: uuid.UUID, db: AsyncSession = Depends(get_db)) -> dict:
    tile = await db.get(Tile, tile_id)
    if not tile:
        raise _err("Tile not found", "TILE_NOT_FOUND", 404)
    return _ok(TileResponse.model_validate(tile).model_dump())
