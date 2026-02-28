import uuid
from datetime import datetime
from typing import Optional
import enum

from sqlalchemy import String, DateTime, Integer, Text, Enum as SAEnum, func
from sqlalchemy.dialects.postgresql import UUID, JSONB
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base


class ProjectStatus(str, enum.Enum):
    PENDING = "pending"
    PROCESSING = "processing"
    COMPLETED = "completed"
    FAILED = "failed"


class Project(Base):
    __tablename__ = "projects"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    status: Mapped[ProjectStatus] = mapped_column(
        SAEnum(ProjectStatus, name="projectstatus"), default=ProjectStatus.PENDING, nullable=False
    )
    room_photo_url: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    room_photo_key: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    claude_room_analysis: Mapped[Optional[dict]] = mapped_column(JSONB, nullable=True)
    total_combinations: Mapped[int] = mapped_column(Integer, default=0)
    completed_combinations: Mapped[int] = mapped_column(Integer, default=0)
    error_message: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now()
    )

    tiles: Mapped[list["Tile"]] = relationship("Tile", back_populates="project", cascade="all, delete-orphan")
    combinations: Mapped[list["Combination"]] = relationship(
        "Combination", back_populates="project", cascade="all, delete-orphan"
    )
