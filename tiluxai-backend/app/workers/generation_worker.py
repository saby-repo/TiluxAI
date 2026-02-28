import asyncio

from celery import Celery
import structlog

from app.config import settings

logger = structlog.get_logger(__name__)

celery_app = Celery(
    "tiluxai",
    broker=settings.redis_url,
    backend=settings.redis_url,
)

celery_app.conf.update(
    task_serializer="json",
    accept_content=["json"],
    result_serializer="json",
    timezone="UTC",
    enable_utc=True,
    task_track_started=True,
    task_acks_late=True,
    worker_prefetch_multiplier=1,
)


@celery_app.task(bind=True, name="tiluxai.generate_project", max_retries=0)
def generate_project_task(self, project_id: str) -> dict:
    """
    Celery task that runs the full generation pipeline for a project.
    """
    logger.info("celery_task_started", task_id=self.request.id, project_id=project_id)

    async def _run() -> None:
        from app.database import AsyncSessionLocal
        from app.services.pipeline_service import pipeline_service

        async with AsyncSessionLocal() as session:
            await pipeline_service.run(project_id, session)

    asyncio.run(_run())
    logger.info("celery_task_complete", task_id=self.request.id, project_id=project_id)
    return {"status": "complete", "project_id": project_id}
