import base64
import copy
import io
import json
import time
import uuid
from pathlib import Path
from typing import Any, Optional

import httpx
import structlog

from app.config import settings

logger = structlog.get_logger(__name__)

WORKFLOW_TEMPLATE_PATH = Path(__file__).parent.parent.parent / "comfyui_workflow_template.json"

COMFYUI_TIMEOUT = 300  # seconds
POLL_INTERVAL = 2  # seconds


class ComfyUIService:
    def __init__(self) -> None:
        self.base_url = settings.comfyui_url
        self.client_id = str(uuid.uuid4())

    def _load_workflow_template(self) -> dict:
        with open(WORKFLOW_TEMPLATE_PATH, "r") as f:
            return json.load(f)

    def _upload_image(self, image_bytes: bytes, filename: str) -> str:
        """Upload an image to ComfyUI and return its server filename."""
        files = {"image": (filename, io.BytesIO(image_bytes), "image/png")}
        data = {"type": "input", "overwrite": "true"}

        with httpx.Client(timeout=60) as client:
            response = client.post(f"{self.base_url}/upload/image", files=files, data=data)
            response.raise_for_status()
            result = response.json()
            return result["name"]

    def _inject_workflow(
        self,
        workflow: dict,
        prompt: str,
        negative_prompt: str,
        room_image_name: str,
        depth_map_name: str,
        floor_mask_name: str,
        wall_mask_name: str,
        tile_ref_name: str,
    ) -> dict:
        """Inject dynamic values into the workflow template."""
        wf = copy.deepcopy(workflow)

        for node_id, node in wf.items():
            node_class = node.get("class_type", "")
            inputs = node.get("inputs", {})

            if node_class == "CLIPTextEncode":
                if inputs.get("_role") == "positive":
                    inputs["text"] = prompt
                elif inputs.get("_role") == "negative":
                    inputs["text"] = negative_prompt

            elif node_class == "LoadImage":
                role = inputs.get("_role", "")
                if role == "room":
                    inputs["image"] = room_image_name
                elif role == "depth":
                    inputs["image"] = depth_map_name
                elif role == "floor_mask":
                    inputs["image"] = floor_mask_name
                elif role == "wall_mask":
                    inputs["image"] = wall_mask_name
                elif role == "tile_ref":
                    inputs["image"] = tile_ref_name

        return wf

    def _queue_prompt(self, workflow: dict) -> str:
        payload = {"prompt": workflow, "client_id": self.client_id}
        with httpx.Client(timeout=30) as client:
            response = client.post(f"{self.base_url}/prompt", json=payload)
            response.raise_for_status()
            return response.json()["prompt_id"]

    def _poll_until_done(self, prompt_id: str) -> dict:
        start = time.time()
        with httpx.Client(timeout=30) as client:
            while time.time() - start < COMFYUI_TIMEOUT:
                response = client.get(f"{self.base_url}/history/{prompt_id}")
                if response.status_code == 200:
                    history = response.json()
                    if prompt_id in history:
                        return history[prompt_id]
                time.sleep(POLL_INTERVAL)

        raise TimeoutError(f"ComfyUI generation timed out after {COMFYUI_TIMEOUT}s")

    def _download_output(self, history: dict) -> bytes:
        outputs = history.get("outputs", {})
        for node_id, node_output in outputs.items():
            images = node_output.get("images", [])
            for image_info in images:
                filename = image_info["filename"]
                subfolder = image_info.get("subfolder", "")
                folder_type = image_info.get("type", "output")

                params = {"filename": filename, "subfolder": subfolder, "type": folder_type}
                with httpx.Client(timeout=60) as client:
                    response = client.get(f"{self.base_url}/view", params=params)
                    response.raise_for_status()
                    return response.content

        raise ValueError("No output images found in ComfyUI history")

    def generate(
        self,
        prompt: str,
        negative_prompt: str,
        room_image_bytes: bytes,
        depth_map_bytes: bytes,
        floor_mask_bytes: bytes,
        wall_mask_bytes: bytes,
        tile_ref_bytes: bytes,
        combination_id: str,
    ) -> bytes:
        """
        Full ComfyUI generation pipeline.
        Returns the generated render as JPEG bytes.
        """
        logger.info("comfyui_generation_start", combination_id=combination_id)

        # Upload all images to ComfyUI
        room_name = self._upload_image(room_image_bytes, f"room_{combination_id}.png")
        depth_name = self._upload_image(depth_map_bytes, f"depth_{combination_id}.png")
        floor_name = self._upload_image(floor_mask_bytes, f"floor_{combination_id}.png")
        wall_name = self._upload_image(wall_mask_bytes, f"wall_{combination_id}.png")
        tile_name = self._upload_image(tile_ref_bytes, f"tile_{combination_id}.png")

        # Load and inject workflow
        workflow = self._load_workflow_template()
        injected = self._inject_workflow(
            workflow, prompt, negative_prompt, room_name, depth_name, floor_name, wall_name, tile_name
        )

        # Queue prompt
        prompt_id = self._queue_prompt(injected)
        logger.info("comfyui_prompt_queued", prompt_id=prompt_id, combination_id=combination_id)

        # Poll for completion
        history = self._poll_until_done(prompt_id)

        # Download output image
        image_bytes = self._download_output(history)
        logger.info("comfyui_generation_complete", combination_id=combination_id, size=len(image_bytes))

        return image_bytes


comfyui_service = ComfyUIService()
