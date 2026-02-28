import io
from typing import Optional

import numpy as np
import structlog
from PIL import Image

from app.config import settings

logger = structlog.get_logger(__name__)


class DepthService:
    """
    Depth Anything V2 monocular depth estimation for ControlNet conditioning.
    """

    def __init__(self) -> None:
        self._pipe = None

    def _load_model(self) -> None:
        if self._pipe is not None:
            return

        from transformers import pipeline as hf_pipeline
        import torch

        device = 0 if __import__("torch").cuda.is_available() else -1
        logger.info("depth_model_loading", model=settings.depth_model, device=device)

        self._pipe = hf_pipeline(
            task="depth-estimation",
            model=settings.depth_model,
            device=device,
        )
        logger.info("depth_model_loaded")

    def estimate_depth(self, image_bytes: bytes) -> bytes:
        """
        Run depth estimation on a room image.
        Returns the depth map as a PNG (grayscale, normalized 0-255).
        """
        self._load_model()

        pil_image = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        original_size = pil_image.size

        logger.info("depth_estimation_start", size=original_size)
        result = self._pipe(pil_image)
        depth_map = result["depth"]

        # Resize depth map back to original image dimensions
        depth_map = depth_map.resize(original_size, Image.BILINEAR)

        # Normalize to 0–255 grayscale
        depth_array = np.array(depth_map, dtype=np.float32)
        d_min, d_max = depth_array.min(), depth_array.max()
        if d_max - d_min > 0:
            depth_normalized = ((depth_array - d_min) / (d_max - d_min) * 255).astype(np.uint8)
        else:
            depth_normalized = np.zeros_like(depth_array, dtype=np.uint8)

        depth_pil = Image.fromarray(depth_normalized, mode="L")
        buf = io.BytesIO()
        depth_pil.save(buf, format="PNG")
        logger.info("depth_estimation_complete")
        return buf.getvalue()

    def create_fallback_depth(self, image_bytes: bytes) -> bytes:
        """
        Simple geometric depth fallback: gradient from top (far=dark) to bottom (near=bright).
        """
        pil_image = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        w, h = pil_image.size

        gradient = np.linspace(0, 255, h, dtype=np.uint8)
        depth_array = np.tile(gradient[:, np.newaxis], (1, w))

        depth_pil = Image.fromarray(depth_array, mode="L")
        buf = io.BytesIO()
        depth_pil.save(buf, format="PNG")
        return buf.getvalue()


depth_service = DepthService()
