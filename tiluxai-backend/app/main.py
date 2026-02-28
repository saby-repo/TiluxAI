from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
import structlog

from app.config import settings
from app.routers import projects, tiles, combinations, websocket

logger = structlog.get_logger(__name__)

app = FastAPI(
    title="TiluxAI API",
    description="AI-powered tile visualization backend",
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.exception_handler(Exception)
async def global_exception_handler(request: Request, exc: Exception) -> JSONResponse:
    logger.error("unhandled_exception", path=request.url.path, error=str(exc), exc_info=exc)
    return JSONResponse(
        status_code=500,
        content={"success": False, "data": None, "error": "Internal server error", "error_code": "INTERNAL_ERROR"},
    )


app.include_router(projects.router, prefix="/api/v1")
app.include_router(tiles.router, prefix="/api/v1")
app.include_router(combinations.router, prefix="/api/v1")
app.include_router(websocket.router)


@app.get("/health")
async def health_check() -> dict:
    return {"status": "healthy", "service": "tiluxai-api"}


@app.on_event("startup")
async def startup_event() -> None:
    logger.info("tiluxai_api_started", env=settings.app_env)
