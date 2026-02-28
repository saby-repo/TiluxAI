import asyncio
import uuid
from typing import Any, Optional

import structlog
from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import settings
from app.models.combination import Combination, CombinationStatus
from app.models.project import Project, ProjectStatus
from app.models.tile import Tile
from app.services.claude_service import claude_service
from app.services.comfyui_service import comfyui_service
from app.services.depth_service import depth_service
from app.services.sam2_service import sam2_service
from app.services.storage_service import storage_service
from app.websocket.progress_manager import progress_manager

logger = structlog.get_logger(__name__)


class PipelineService:
    async def run(self, project_id: str, db: AsyncSession) -> None:
        pid = str(project_id)
        try:
            await self._run_pipeline(pid, db)
        except Exception as exc:
            logger.error("pipeline_failed", project_id=pid, error=str(exc), exc_info=exc)
            await db.execute(
                update(Project)
                .where(Project.id == project_id)
                .values(status=ProjectStatus.FAILED, error_message=str(exc))
            )
            await db.commit()
            await progress_manager.broadcast(pid, {"type": "error", "message": str(exc)})

    async def _run_pipeline(self, project_id: str, db: AsyncSession) -> None:
        # Step 1: Validate project
        project = await db.get(Project, uuid.UUID(project_id))
        if not project:
            raise ValueError(f"Project {project_id} not found")
        if not project.room_photo_key:
            raise ValueError("Project has no room photo")

        tiles_result = await db.execute(
            select(Tile).where(Tile.project_id == project.id).order_by(Tile.position)
        )
        tiles = tiles_result.scalars().all()
        if not tiles:
            raise ValueError("Project has no tiles")

        # Step 2: Set processing status
        project.status = ProjectStatus.PROCESSING
        await db.commit()
        await progress_manager.broadcast(project_id, {"type": "stage", "message": "Analyzing room geometry..."})

        # Step 3: Download room photo
        room_bytes = storage_service.download_bytes(project.room_photo_key)

        # Step 4: Depth estimation
        try:
            depth_bytes = depth_service.estimate_depth(room_bytes)
        except Exception as exc:
            logger.warning("depth_estimation_failed_using_fallback", error=str(exc))
            depth_bytes = depth_service.create_fallback_depth(room_bytes)

        depth_key = f"projects/{project_id}/processing/depth_map.png"
        storage_service.upload_bytes(depth_key, depth_bytes, "image/png")

        # Step 5: Surface segmentation
        await progress_manager.broadcast(project_id, {"type": "stage", "message": "Segmenting floor and wall surfaces..."})
        try:
            floor_bytes, wall_bytes = sam2_service.segment_surfaces(room_bytes)
        except Exception as exc:
            logger.warning("sam2_segmentation_failed_using_fallback", error=str(exc))
            floor_bytes, wall_bytes = sam2_service.create_fallback_masks(room_bytes)

        floor_key = f"projects/{project_id}/processing/floor_mask.png"
        wall_key = f"projects/{project_id}/processing/wall_mask.png"
        storage_service.upload_bytes(floor_key, floor_bytes, "image/png")
        storage_service.upload_bytes(wall_key, wall_bytes, "image/png")

        # Step 6: Claude analysis
        await progress_manager.broadcast(project_id, {"type": "stage", "message": "TiluxAI analyzing your tiles..."})
        tile_images = [storage_service.download_bytes(t.image_key) for t in tiles if t.image_key]

        claude_result = claude_service.analyze_room_and_tiles(room_bytes, tile_images)

        # Step 7: Save Claude analysis to project and tiles
        project.claude_room_analysis = claude_result.get("room_analysis", {})
        tile_analyses = claude_result.get("tile_analyses", [])
        for tile_analysis in tile_analyses:
            tile_idx = tile_analysis.get("tile_index", 0) - 1
            if 0 <= tile_idx < len(tiles):
                tiles[tile_idx].claude_analysis = tile_analysis

        combinations_plan = claude_result.get("combinations", [])

        # Step 8: Create combination records in DB
        combination_records = []
        for i, plan in enumerate(combinations_plan):
            floor_tile_idx = plan.get("floor_tile_index")
            floor_tile_id = tiles[floor_tile_idx - 1].id if floor_tile_idx and 0 < floor_tile_idx <= len(tiles) else None

            wall_tile_indices = plan.get("wall_tile_indices", [])
            wall_tile_ids = [
                str(tiles[wi - 1].id) for wi in wall_tile_indices if 0 < wi <= len(tiles)
            ]

            combo = Combination(
                project_id=project.id,
                name=plan.get("name", f"Combination {i + 1}"),
                description=plan.get("description", ""),
                floor_tile_id=floor_tile_id,
                wall_tile_ids=wall_tile_ids,
                feature_wall_tile_index=plan.get("feature_wall_tile_index"),
                tiles_used={
                    "floor_tile_index": floor_tile_idx,
                    "wall_tile_indices": wall_tile_indices,
                    "skipped_tile_indices": plan.get("skipped_tile_indices", []),
                },
                generation_prompt=plan.get("generation_prompt", ""),
                negative_prompt=plan.get("negative_prompt", ""),
                mood=plan.get("mood", ""),
                reasoning=plan.get("reasoning", ""),
                status=CombinationStatus.PENDING,
                position=i,
            )
            db.add(combo)
            combination_records.append(combo)

        project.total_combinations = len(combination_records)
        project.completed_combinations = 0
        await db.commit()

        # Step 9: Generate combinations (up to MAX_CONCURRENT_GENERATIONS in parallel)
        semaphore = asyncio.Semaphore(settings.max_concurrent_generations)
        tasks = [
            self._generate_combination(
                project_id=project_id,
                combination=combo,
                combo_plan=plan,
                tiles=tiles,
                room_bytes=room_bytes,
                depth_bytes=depth_bytes,
                floor_bytes=floor_bytes,
                wall_bytes=wall_bytes,
                total=len(combination_records),
                db=db,
                semaphore=semaphore,
            )
            for combo, plan in zip(combination_records, combinations_plan)
        ]
        await asyncio.gather(*tasks, return_exceptions=True)

        # Step 10: Finalize project
        project.status = ProjectStatus.COMPLETED
        await db.commit()
        await progress_manager.broadcast(project_id, {"type": "completed", "total": len(combination_records)})
        logger.info("pipeline_complete", project_id=project_id)

    async def _generate_combination(
        self,
        project_id: str,
        combination: Combination,
        combo_plan: dict,
        tiles: list,
        room_bytes: bytes,
        depth_bytes: bytes,
        floor_bytes: bytes,
        wall_bytes: bytes,
        total: int,
        db: AsyncSession,
        semaphore: asyncio.Semaphore,
    ) -> None:
        async with semaphore:
            await progress_manager.broadcast(
                project_id,
                {
                    "type": "combination_progress",
                    "current": combination.position + 1,
                    "total": total,
                    "combination_name": combination.name,
                },
            )

            combination.status = CombinationStatus.GENERATING
            await db.commit()

            try:
                # Determine tile reference image (floor tile or first wall tile)
                floor_tile_idx = combo_plan.get("floor_tile_index")
                wall_tile_indices = combo_plan.get("wall_tile_indices", [])

                ref_tile_idx = floor_tile_idx or (wall_tile_indices[0] if wall_tile_indices else None)
                if ref_tile_idx and 0 < ref_tile_idx <= len(tiles) and tiles[ref_tile_idx - 1].image_key:
                    tile_ref_bytes = storage_service.download_bytes(tiles[ref_tile_idx - 1].image_key)
                else:
                    tile_ref_bytes = room_bytes  # fallback

                render_bytes = await asyncio.get_event_loop().run_in_executor(
                    None,
                    lambda: comfyui_service.generate(
                        prompt=combination.generation_prompt or "",
                        negative_prompt=combination.negative_prompt or "",
                        room_image_bytes=room_bytes,
                        depth_map_bytes=depth_bytes,
                        floor_mask_bytes=floor_bytes,
                        wall_mask_bytes=wall_bytes,
                        tile_ref_bytes=tile_ref_bytes,
                        combination_id=str(combination.id),
                    ),
                )

                render_key = f"projects/{project_id}/combinations/{combination.id}/render.jpg"
                render_url = storage_service.upload_bytes(render_key, render_bytes, "image/jpeg")

                combination.render_url = render_url
                combination.render_key = render_key
                combination.status = CombinationStatus.COMPLETED

                project = await db.get(Project, combination.project_id)
                if project:
                    project.completed_combinations = (project.completed_combinations or 0) + 1

                await db.commit()

                await progress_manager.broadcast(
                    project_id,
                    {
                        "type": "combination_ready",
                        "combination_id": str(combination.id),
                        "render_url": render_url,
                    },
                )

            except Exception as exc:
                logger.error("combination_generation_failed", combination_id=str(combination.id), error=str(exc))
                combination.status = CombinationStatus.FAILED
                await db.commit()


pipeline_service = PipelineService()
