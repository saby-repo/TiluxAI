import uuid
from datetime import datetime
from typing import Optional
import enum

from sqlalchemy import String, DateTime, Integer, Text, Boolean, ForeignKey, Enum as SAEnum, func
from sqlalchemy.dialects.postgresql import UUID, JSONB
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database import Base


class CombinationStatus(str, enum.Enum):
    PENDING = "pending"
    GENERATING = "generating"
    COMPLETED = "completed"
    FAILED = "failed"


class Combination(Base):
    __tablename__ = "combinations"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    project_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("projects.id", ondelete="CASCADE"), nullable=False)
    name: Mapped[str] = mapped_column(String(255), nullable=False)
    description: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    render_url: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    render_key: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    floor_tile_id: Mapped[Optional[uuid.UUID]] = mapped_column(UUID(as_uuid=True), ForeignKey("tiles.id", ondelete="SET NULL"), nullable=True)
    wall_tile_ids: Mapped[Optional[list]] = mapped_column(JSONB, nullable=True)
    feature_wall_tile_index: Mapped[Optional[int]] = mapped_column(Integer, nullable=True)
    tiles_used: Mapped[Optional[dict]] = mapped_column(JSONB, nullable=True)
    generation_prompt: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    negative_prompt: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    mood: Mapped[Optional[str]] = mapped_column(String(50), nullable=True)
    reasoning: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    is_favorite: Mapped[bool] = mapped_column(Boolean, default=False)
    status: Mapped[CombinationStatus] = mapped_column(
        SAEnum(CombinationStatus, name="combinationstatus"), default=CombinationStatus.PENDING, nullable=False
    )
    position: Mapped[int] = mapped_column(Integer, default=0)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())

    project: Mapped["Project"] = relationship("Project", back_populates="combinations")
    floor_tile: Mapped[Optional["Tile"]] = relationship("Tile", foreign_keys=[floor_tile_id])
