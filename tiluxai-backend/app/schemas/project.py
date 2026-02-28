from __future__ import annotations
import uuid
from datetime import datetime
from typing import Optional, List, Any
from pydantic import BaseModel, ConfigDict

from app.models.project import ProjectStatus


class ProjectCreate(BaseModel):
    name: str


class ProjectStatusResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    status: ProjectStatus
    total_combinations: int
    completed_combinations: int
    error_message: Optional[str] = None


class ProjectResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    name: str
    status: ProjectStatus
    room_photo_url: Optional[str] = None
    claude_room_analysis: Optional[Any] = None
    total_combinations: int
    completed_combinations: int
    error_message: Optional[str] = None
    created_at: datetime
    updated_at: datetime
    tiles: List[Any] = []
    combinations: List[Any] = []


class ProjectListResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    name: str
    status: ProjectStatus
    room_photo_url: Optional[str] = None
    total_combinations: int
    completed_combinations: int
    created_at: datetime
    updated_at: datetime


class PaginatedProjects(BaseModel):
    items: List[ProjectListResponse]
    total: int
    page: int
    page_size: int
