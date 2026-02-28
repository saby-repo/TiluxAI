from __future__ import annotations
import uuid
from datetime import datetime
from typing import Optional, Any, List
from pydantic import BaseModel, ConfigDict

from app.models.combination import CombinationStatus


class CombinationResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    project_id: uuid.UUID
    name: str
    description: Optional[str] = None
    render_url: Optional[str] = None
    floor_tile_id: Optional[uuid.UUID] = None
    wall_tile_ids: Optional[List[Any]] = None
    feature_wall_tile_index: Optional[int] = None
    tiles_used: Optional[Any] = None
    generation_prompt: Optional[str] = None
    negative_prompt: Optional[str] = None
    mood: Optional[str] = None
    reasoning: Optional[str] = None
    is_favorite: bool
    status: CombinationStatus
    position: int
    created_at: datetime


class CombinationFavoriteResponse(BaseModel):
    id: uuid.UUID
    is_favorite: bool
