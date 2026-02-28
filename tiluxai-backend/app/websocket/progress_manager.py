import asyncio
import json
from collections import defaultdict
from typing import Any

from fastapi import WebSocket
import structlog

logger = structlog.get_logger(__name__)


class ProgressManager:
    def __init__(self) -> None:
        self._connections: dict[str, list[WebSocket]] = defaultdict(list)
        self._lock = asyncio.Lock()

    async def connect(self, project_id: str, websocket: WebSocket) -> None:
        await websocket.accept()
        async with self._lock:
            self._connections[project_id].append(websocket)
        logger.info("ws_client_connected", project_id=project_id, total=len(self._connections[project_id]))

    async def disconnect(self, project_id: str, websocket: WebSocket) -> None:
        async with self._lock:
            connections = self._connections.get(project_id, [])
            if websocket in connections:
                connections.remove(websocket)
            if not connections:
                self._connections.pop(project_id, None)
        logger.info("ws_client_disconnected", project_id=project_id)

    async def broadcast(self, project_id: str, event: dict[str, Any]) -> None:
        message = json.dumps(event)
        async with self._lock:
            connections = list(self._connections.get(project_id, []))

        dead = []
        for ws in connections:
            try:
                await ws.send_text(message)
            except Exception as exc:
                logger.warning("ws_send_failed", project_id=project_id, error=str(exc))
                dead.append(ws)

        if dead:
            async with self._lock:
                for ws in dead:
                    try:
                        self._connections[project_id].remove(ws)
                    except ValueError:
                        pass

    async def cleanup(self, project_id: str) -> None:
        async with self._lock:
            connections = self._connections.pop(project_id, [])
        for ws in connections:
            try:
                await ws.close()
            except Exception:
                pass


progress_manager = ProgressManager()
