import io
import os
from typing import tuple as Tuple

import numpy as np
import structlog
from PIL import Image

logger = structlog.get_logger(__name__)


class SAM2Service:
    """
    SAM2-based floor and wall surface segmentation.
    Uses automatic mask generation with heuristics to identify floor vs wall regions.
    """

    def __init__(self) -> None:
        self._model = None
        self._predictor = None

    def _load_model(self) -> None:
        if self._model is not None:
            return

        from sam2.build_sam import build_sam2
        from sam2.sam2_image_predictor import SAM2ImagePredictor
        import torch

        checkpoint_path = os.path.join("models", "sam2", os.environ.get("SAM2_CHECKPOINT", "sam2_hiera_large.pt"))
        config = os.environ.get("SAM2_CONFIG", "sam2_hiera_l.yaml")

        device = "cuda" if torch.cuda.is_available() else "cpu"
        logger.info("sam2_loading", checkpoint=checkpoint_path, device=device)

        self._model = build_sam2(config, checkpoint_path, device=device)
        self._predictor = SAM2ImagePredictor(self._model)
        logger.info("sam2_loaded")

    def segment_surfaces(self, image_bytes: bytes) -> Tuple[bytes, bytes]:
        """
        Segment floor and wall regions from a room image.
        Returns (floor_mask_png_bytes, wall_mask_png_bytes)
        """
        self._load_model()

        pil_image = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        np_image = np.array(pil_image)
        h, w = np_image.shape[:2]

        self._predictor.set_image(np_image)

        # Heuristic: floor is typically in the lower 40% of the image (center-bottom)
        # Wall is in the upper 60% and sides
        floor_point = np.array([[w // 2, int(h * 0.85)]])
        wall_point = np.array([[w // 2, int(h * 0.25)]])

        floor_mask = self._predict_mask(floor_point, h, w)
        wall_mask = self._predict_mask(wall_point, h, w)

        # Ensure masks don't heavily overlap — subtract floor from wall
        overlap = np.logical_and(floor_mask, wall_mask)
        wall_mask[overlap] = False

        floor_png = self._mask_to_png(floor_mask)
        wall_png = self._mask_to_png(wall_mask)

        logger.info("sam2_segmentation_complete", floor_pixels=int(floor_mask.sum()), wall_pixels=int(wall_mask.sum()))
        return floor_png, wall_png

    def _predict_mask(self, point: np.ndarray, h: int, w: int) -> np.ndarray:
        import torch
        point_labels = np.array([1])
        masks, scores, _ = self._predictor.predict(
            point_coords=point,
            point_labels=point_labels,
            multimask_output=True,
        )
        best_idx = int(np.argmax(scores))
        mask = masks[best_idx]
        return mask.astype(bool)

    def _mask_to_png(self, mask: np.ndarray) -> bytes:
        pil_mask = Image.fromarray((mask * 255).astype(np.uint8), mode="L")
        buf = io.BytesIO()
        pil_mask.save(buf, format="PNG")
        return buf.getvalue()

    def create_fallback_masks(self, image_bytes: bytes) -> Tuple[bytes, bytes]:
        """
        Geometric fallback masks when SAM2 is unavailable.
        Floor = bottom 40%, Wall = upper 65%.
        """
        pil_image = Image.open(io.BytesIO(image_bytes)).convert("RGB")
        w, h = pil_image.size

        floor_mask = np.zeros((h, w), dtype=np.uint8)
        floor_mask[int(h * 0.60):, :] = 255

        wall_mask = np.zeros((h, w), dtype=np.uint8)
        wall_mask[: int(h * 0.65), :] = 255

        def to_png(arr: np.ndarray) -> bytes:
            buf = io.BytesIO()
            Image.fromarray(arr, mode="L").save(buf, format="PNG")
            return buf.getvalue()

        return to_png(floor_mask), to_png(wall_mask)


sam2_service = SAM2Service()
