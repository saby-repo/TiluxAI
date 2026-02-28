import uuid
from typing import Any

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.models.combination import Combination
from app.schemas.combination import CombinationResponse, CombinationFavoriteResponse

router = APIRouter(tags=["combinations"])


def _ok(data: Any) -> dict:
    return {"success": True, "data": data, "error": None, "error_code": None}


def _err(message: str, code: str, status_code: int = 400) -> HTTPException:
    return HTTPException(
        status_code=status_code,
        detail={"success": False, "data": None, "error": message, "error_code": code},
    )


@router.get("/projects/{project_id}/combinations")
async def list_combinations(
    project_id: uuid.UUID,
    mood: str | None = None,
    favorites_only: bool = False,
    db: AsyncSession = Depends(get_db),
) -> dict:
    query = select(Combination).where(Combination.project_id == project_id).order_by(Combination.position)
    if mood:
        query = query.where(Combination.mood == mood)
    if favorites_only:
        query = query.where(Combination.is_favorite == True)  # noqa: E712

    result = await db.execute(query)
    combinations = result.scalars().all()
    return _ok([CombinationResponse.model_validate(c).model_dump() for c in combinations])


@router.get("/combinations/{combination_id}")
async def get_combination(combination_id: uuid.UUID, db: AsyncSession = Depends(get_db)) -> dict:
    combo = await db.get(Combination, combination_id)
    if not combo:
        raise _err("Combination not found", "COMBINATION_NOT_FOUND", 404)
    return _ok(CombinationResponse.model_validate(combo).model_dump())


@router.patch("/combinations/{combination_id}/favorite")
async def toggle_favorite(combination_id: uuid.UUID, db: AsyncSession = Depends(get_db)) -> dict:
    combo = await db.get(Combination, combination_id)
    if not combo:
        raise _err("Combination not found", "COMBINATION_NOT_FOUND", 404)
    combo.is_favorite = not combo.is_favorite
    await db.flush()
    return _ok(CombinationFavoriteResponse(id=combo.id, is_favorite=combo.is_favorite).model_dump())
