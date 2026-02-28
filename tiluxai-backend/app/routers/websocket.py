import uuid

from fastapi import APIRouter, WebSocket, WebSocketDisconnect
import structlog

from app.websocket.progress_manager import progress_manager

logger = structlog.get_logger(__name__)
router = APIRouter(tags=["websocket"])


@router.websocket("/ws/projects/{project_id}/progress")
async def project_progress_ws(websocket: WebSocket, project_id: uuid.UUID) -> None:
    pid = str(project_id)
    await progress_manager.connect(pid, websocket)
    try:
        while True:
            # Keep connection alive; server pushes events via progress_manager
            data = await websocket.receive_text()
            # Handle ping/pong from client
            if data == "ping":
                await websocket.send_text("pong")
    except WebSocketDisconnect:
        logger.info("ws_client_disconnected", project_id=pid)
    finally:
        await progress_manager.disconnect(pid, websocket)
