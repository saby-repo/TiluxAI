from pydantic_settings import BaseSettings, SettingsConfigDict
from functools import lru_cache
from typing import List


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8", extra="ignore")

    # Anthropic
    anthropic_api_key: str = ""

    # Database
    database_url: str = "postgresql+asyncpg://tiluxai:password@localhost:5432/tiluxai"
    sync_database_url: str = "postgresql+psycopg2://tiluxai:password@localhost:5432/tiluxai"

    # Redis / Celery
    redis_url: str = "redis://localhost:6379/0"

    # MinIO
    minio_endpoint: str = "localhost:9000"
    minio_access_key: str = "tiluxai"
    minio_secret_key: str = "tiluxai_secret"
    minio_bucket: str = "tiluxai"
    minio_secure: bool = False

    # ComfyUI
    comfyui_url: str = "http://localhost:8188"

    # AI Models
    sam2_checkpoint: str = "sam2_hiera_large.pt"
    sam2_config: str = "sam2_hiera_l.yaml"
    depth_model: str = "depth-anything/Depth-Anything-V2-Large-hf"

    # App settings
    max_concurrent_generations: int = 4
    max_tiles_per_project: int = 10
    cors_origins: List[str] = ["http://localhost:3000", "http://localhost:8080"]
    app_env: str = "development"
    log_level: str = "INFO"

    @property
    def public_minio_url(self) -> str:
        scheme = "https" if self.minio_secure else "http"
        return f"{scheme}://{self.minio_endpoint}"


@lru_cache()
def get_settings() -> Settings:
    return Settings()


settings = get_settings()
