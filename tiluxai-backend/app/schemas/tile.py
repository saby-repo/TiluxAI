from __future__ import annotations
import uuid
from datetime import datetime
from typing import Optional, Any
from pydantic import BaseModel, ConfigDict


class TileResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    project_id: uuid.UUID
    image_url: Optional[str] = None
    original_filename: str
    claude_analysis: Optional[Any] = None
    position: int
    created_at: datetime
