"""Initial schema

Revision ID: 001
Revises:
Create Date: 2024-01-01 00:00:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision: str = "001"
down_revision: Union[str, None] = None
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.execute("CREATE TYPE projectstatus AS ENUM ('pending', 'processing', 'completed', 'failed')")
    op.execute("CREATE TYPE combinationstatus AS ENUM ('pending', 'generating', 'completed', 'failed')")

    op.create_table(
        "projects",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column("name", sa.String(255), nullable=False),
        sa.Column(
            "status",
            sa.Enum("pending", "processing", "completed", "failed", name="projectstatus"),
            nullable=False,
            server_default="pending",
        ),
        sa.Column("room_photo_url", sa.Text, nullable=True),
        sa.Column("room_photo_key", sa.Text, nullable=True),
        sa.Column("claude_room_analysis", postgresql.JSONB, nullable=True),
        sa.Column("total_combinations", sa.Integer, nullable=False, server_default="0"),
        sa.Column("completed_combinations", sa.Integer, nullable=False, server_default="0"),
        sa.Column("error_message", sa.Text, nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
    )

    op.create_table(
        "tiles",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column("project_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("projects.id", ondelete="CASCADE"), nullable=False),
        sa.Column("image_url", sa.Text, nullable=True),
        sa.Column("image_key", sa.Text, nullable=True),
        sa.Column("original_filename", sa.String(500), nullable=False),
        sa.Column("claude_analysis", postgresql.JSONB, nullable=True),
        sa.Column("position", sa.Integer, nullable=False, server_default="0"),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
    )
    op.create_index("ix_tiles_project_id", "tiles", ["project_id"])

    op.create_table(
        "combinations",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column("project_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("projects.id", ondelete="CASCADE"), nullable=False),
        sa.Column("name", sa.String(255), nullable=False),
        sa.Column("description", sa.Text, nullable=True),
        sa.Column("render_url", sa.Text, nullable=True),
        sa.Column("render_key", sa.Text, nullable=True),
        sa.Column("floor_tile_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("tiles.id", ondelete="SET NULL"), nullable=True),
        sa.Column("wall_tile_ids", postgresql.JSONB, nullable=True),
        sa.Column("feature_wall_tile_index", sa.Integer, nullable=True),
        sa.Column("tiles_used", postgresql.JSONB, nullable=True),
        sa.Column("generation_prompt", sa.Text, nullable=True),
        sa.Column("negative_prompt", sa.Text, nullable=True),
        sa.Column("mood", sa.String(50), nullable=True),
        sa.Column("reasoning", sa.Text, nullable=True),
        sa.Column("is_favorite", sa.Boolean, nullable=False, server_default="false"),
        sa.Column(
            "status",
            sa.Enum("pending", "generating", "completed", "failed", name="combinationstatus"),
            nullable=False,
            server_default="pending",
        ),
        sa.Column("position", sa.Integer, nullable=False, server_default="0"),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now()),
    )
    op.create_index("ix_combinations_project_id", "combinations", ["project_id"])


def downgrade() -> None:
    op.drop_table("combinations")
    op.drop_table("tiles")
    op.drop_table("projects")
    op.execute("DROP TYPE combinationstatus")
    op.execute("DROP TYPE projectstatus")
