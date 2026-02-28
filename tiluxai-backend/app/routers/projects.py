import uuid
from typing import Any

from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Form, status
from sqlalchemy import select, func, delete
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.database import get_db
from app.models.project import Project, ProjectStatus
from app.models.tile import Tile
from app.schemas.project import ProjectCreate, ProjectResponse, ProjectListResponse, PaginatedProjects, ProjectStatusResponse
from app.schemas.tile import TileResponse
from app.services.storage_service import storage_service
from app.config import settings
import structlog

logger = structlog.get_logger(__name__)
router = APIRouter(tags=["projects"])


def _ok(data: Any) -> dict:
    return {"success": True, "data": data, "error": None, "error_code": None}


def _err(message: str, code: str, status_code: int = 400) -> HTTPException:
    return HTTPException(
        status_code=status_code,
        detail={"success": False, "data": None, "error": message, "error_code": code},
    )


@router.post("/projects", status_code=status.HTTP_201_CREATED)
async def create_project(payload: ProjectCreate, db: AsyncSession = Depends(get_db)) -> dict:
    project = Project(name=payload.name or f"Project {uuid.uuid4().hex[:6].upper()}")
    db.add(project)
    await db.flush()
    await db.refresh(project)
    return _ok(ProjectListResponse.model_validate(project).model_dump())


@router.get("/projects")
async def list_projects(
    page: int = 1,
    page_size: int = 20,
    db: AsyncSession = Depends(get_db),
) -> dict:
    offset = (page - 1) * page_size
    total_result = await db.execute(select(func.count()).select_from(Project))
    total = total_result.scalar_one()

    result = await db.execute(
        select(Project).order_by(Project.created_at.desc()).offset(offset).limit(page_size)
    )
    projects = result.scalars().all()

    return _ok(
        PaginatedProjects(
            items=[ProjectListResponse.model_validate(p) for p in projects],
            total=total,
            page=page,
            page_size=page_size,
        ).model_dump()
    )


@router.get("/projects/{project_id}")
async def get_project(project_id: uuid.UUID, db: AsyncSession = Depends(get_db)) -> dict:
    result = await db.execute(
        select(Project)
        .options(selectinload(Project.tiles), selectinload(Project.combinations))
        .where(Project.id == project_id)
    )
    project = result.scalar_one_or_none()
    if not project:
        raise _err("Project not found", "PROJECT_NOT_FOUND", 404)

    from app.schemas.tile import TileResponse
    from app.schemas.combination import CombinationResponse

    data = ProjectResponse.model_validate(project).model_dump()
    data["tiles"] = [TileResponse.model_validate(t).model_dump() for t in project.tiles]
    data["combinations"] = [CombinationResponse.model_validate(c).model_dump() for c in project.combinations]
    return _ok(data)


@router.delete("/projects/{project_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_project(project_id: uuid.UUID, db: AsyncSession = Depends(get_db)) -> None:
    project = await db.get(Project, project_id)
    if not project:
        raise _err("Project not found", "PROJECT_NOT_FOUND", 404)

    # Delete MinIO objects
    storage_service.delete_prefix(f"projects/{project_id}/")

    await db.delete(project)
    await db.flush()


@router.post("/projects/{project_id}/room-photo")
async def upload_room_photo(
    project_id: uuid.UUID,
    file: UploadFile = File(...),
    db: AsyncSession = Depends(get_db),
) -> dict:
    project = await db.get(Project, project_id)
    if not project:
        raise _err("Project not found", "PROJECT_NOT_FOUND", 404)

    if file.content_type not in ("image/jpeg", "image/png", "image/jpg"):
        raise _err("Only JPEG and PNG images are accepted", "INVALID_FILE_TYPE", 422)

    image_bytes = await file.read()
    if len(image_bytes) > 10 * 1024 * 1024:
        raise _err("File exceeds 10MB limit", "FILE_TOO_LARGE", 422)

    key = f"projects/{project_id}/room.jpg"
    url = storage_service.upload_bytes(key, image_bytes, "image/jpeg")

    project.room_photo_url = url
    project.room_photo_key = key
    await db.flush()

    return _ok({"room_photo_url": url})


@router.post("/projects/{project_id}/tiles")
async def upload_tiles(
    project_id: uuid.UUID,
    files: list[UploadFile] = File(...),
    db: AsyncSession = Depends(get_db),
) -> dict:
    project = await db.get(Project, project_id)
    if not project:
        raise _err("Project not found", "PROJECT_NOT_FOUND", 404)

    existing_count_result = await db.execute(
        select(func.count()).select_from(Tile).where(Tile.project_id == project_id)
    )
    existing_count = existing_count_result.scalar_one()

    if existing_count + len(files) > settings.max_tiles_per_project:
        raise _err(
            f"Maximum {settings.max_tiles_per_project} tiles allowed per project",
            "MAX_TILES_EXCEEDED",
            422,
        )

    uploaded_tiles = []
    for i, file in enumerate(files):
        if file.content_type not in ("image/jpeg", "image/png", "image/jpg"):
            raise _err(f"File {file.filename}: only JPEG and PNG are accepted", "INVALID_FILE_TYPE", 422)

        image_bytes = await file.read()
        if len(image_bytes) > 10 * 1024 * 1024:
            raise _err(f"File {file.filename} exceeds 10MB limit", "FILE_TOO_LARGE", 422)

        tile = Tile(
            project_id=project_id,
            original_filename=file.filename or "tile.jpg",
            position=existing_count + i,
        )
        db.add(tile)
        await db.flush()

        key = f"projects/{project_id}/tiles/{tile.id}.jpg"
        url = storage_service.upload_bytes(key, image_bytes, "image/jpeg")

        tile.image_key = key
        tile.image_url = url
        uploaded_tiles.append(tile)

    await db.flush()
    return _ok([TileResponse.model_validate(t).model_dump() for t in uploaded_tiles])


@router.delete("/projects/{project_id}/tiles/{tile_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_tile(
    project_id: uuid.UUID,
    tile_id: uuid.UUID,
    db: AsyncSession = Depends(get_db),
) -> None:
    result = await db.execute(
        select(Tile).where(Tile.id == tile_id, Tile.project_id == project_id)
    )
    tile = result.scalar_one_or_none()
    if not tile:
        raise _err("Tile not found", "TILE_NOT_FOUND", 404)

    if tile.image_key:
        storage_service.delete_object(tile.image_key)

    await db.delete(tile)
    await db.flush()


@router.post("/projects/{project_id}/generate")
async def start_generation(project_id: uuid.UUID, db: AsyncSession = Depends(get_db)) -> dict:
    project = await db.get(Project, project_id)
    if not project:
        raise _err("Project not found", "PROJECT_NOT_FOUND", 404)

    if not project.room_photo_key:
        raise _err("Upload a room photo before generating", "NO_ROOM_PHOTO", 422)

    tiles_result = await db.execute(
        select(func.count()).select_from(Tile).where(Tile.project_id == project_id)
    )
    if tiles_result.scalar_one() == 0:
        raise _err("Upload at least one tile image before generating", "NO_TILES", 422)

    if project.status == ProjectStatus.PROCESSING:
        raise _err("Generation is already in progress", "ALREADY_PROCESSING", 409)

    from app.workers.generation_worker import generate_project_task
    task = generate_project_task.delay(str(project_id))

    return _ok({"task_id": task.id, "status": "queued"})


@router.get("/projects/{project_id}/status")
async def get_project_status(project_id: uuid.UUID, db: AsyncSession = Depends(get_db)) -> dict:
    project = await db.get(Project, project_id)
    if not project:
        raise _err("Project not found", "PROJECT_NOT_FOUND", 404)
    return _ok(ProjectStatusResponse.model_validate(project).model_dump())


@router.post("/projects/{project_id}/generate-more")
async def generate_more(project_id: uuid.UUID, db: AsyncSession = Depends(get_db)) -> dict:
    project = await db.get(Project, project_id)
    if not project:
        raise _err("Project not found", "PROJECT_NOT_FOUND", 404)

    if project.status != ProjectStatus.COMPLETED:
        raise _err("Project must be completed before generating more", "NOT_COMPLETED", 409)

    from app.workers.generation_worker import generate_project_task
    task = generate_project_task.delay(str(project_id))
    return _ok({"task_id": task.id, "status": "queued"})
