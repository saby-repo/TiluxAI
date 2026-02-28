import base64
import json
from typing import Any

import anthropic
import structlog

from app.config import settings

logger = structlog.get_logger(__name__)

SYSTEM_PROMPT = (
    "You are TiluxAI, an expert interior designer and tile consultant with 20 years of experience. "
    "You analyze construction spaces and tile options to create beautiful, harmonious interior designs. "
    "You always respond with valid JSON only — no markdown, no code fences, no explanations outside the JSON."
)

USER_PROMPT_TEMPLATE = """Analyze this room and the provided tile images to generate tile combination plans.

Room photo is provided. Tile images are labeled Tile 1, Tile 2, etc. (total: {tile_count} tiles).

Return EXACTLY this JSON structure with NO extra text:

{{
  "room_analysis": {{
    "room_type": "bathroom|kitchen|living_room|bedroom|hallway|other",
    "lighting": "bright|moderate|dim",
    "style": "modern|traditional|rustic|industrial|minimalist|mediterranean|other",
    "floor_area_description": "string",
    "wall_area_description": "string",
    "special_notes": "string"
  }},
  "tile_analyses": [
    {{
      "tile_index": 1,
      "color_palette": ["#hex1", "#hex2"],
      "pattern": "solid|geometric|floral|marble|wood_look|mosaic|other",
      "material_look": "ceramic|porcelain|marble|travertine|slate|wood|concrete|other",
      "size_category": "small|medium|large|extra_large",
      "finish": "matte|glossy|satin|textured",
      "best_surfaces": ["floor", "wall", "feature_wall"],
      "style_compatibility": ["modern", "mediterranean"],
      "notes": "string"
    }}
  ],
  "combinations": [
    {{
      "combination_index": 1,
      "name": "Creative evocative name",
      "description": "One sentence describing the overall look and feel",
      "floor_tile_index": 2,
      "wall_tile_indices": [1, 3],
      "feature_wall_tile_index": null,
      "skipped_tile_indices": [4],
      "reasoning": "Why these tiles work together",
      "mood": "cozy|elegant|bold|serene|dramatic|fresh|warm|cool",
      "generation_prompt": "Detailed photorealistic interior render prompt for Stable Diffusion — describe the room with tiles in place, include lighting, materials, photorealism keywords. At least 150 words.",
      "negative_prompt": "ugly, deformed, blurry, low quality, unrealistic, cartoon, anime, drawing, painting"
    }}
  ]
}}

Rules:
- Generate EXACTLY 8 combinations
- Range from conservative to bold across combinations
- Ensure variety in moods and styles
- AI does NOT need to use all tiles in every combination — select the right tile for the right surface
- floor_tile_index and wall_tile_indices reference 1-based tile numbers
- feature_wall_tile_index is optional (null if not used)
- generation_prompt must be detailed and photorealistic (min 150 words)
"""


class ClaudeService:
    def __init__(self) -> None:
        self.client = anthropic.Anthropic(api_key=settings.anthropic_api_key)

    def _image_to_content(self, image_bytes: bytes, label: str) -> list[dict]:
        b64 = base64.standard_b64encode(image_bytes).decode("utf-8")
        media_type = "image/jpeg"
        if image_bytes[:4] == b"\x89PNG":
            media_type = "image/png"
        return [
            {"type": "text", "text": label},
            {
                "type": "image",
                "source": {
                    "type": "base64",
                    "media_type": media_type,
                    "data": b64,
                },
            },
        ]

    def analyze_room_and_tiles(
        self, room_image_bytes: bytes, tile_images: list[bytes]
    ) -> dict[str, Any]:
        content: list[dict] = []

        content.extend(self._image_to_content(room_image_bytes, "Room Photo:"))

        for i, tile_bytes in enumerate(tile_images, start=1):
            content.extend(self._image_to_content(tile_bytes, f"Tile {i}:"))

        content.append({
            "type": "text",
            "text": USER_PROMPT_TEMPLATE.format(tile_count=len(tile_images)),
        })

        logger.info("claude_analysis_start", tile_count=len(tile_images))

        message = self.client.messages.create(
            model="claude-opus-4-20250514",
            max_tokens=8192,
            system=SYSTEM_PROMPT,
            messages=[{"role": "user", "content": content}],
        )

        raw_text = message.content[0].text.strip()

        # Strip markdown code fences if Claude adds them despite instructions
        if raw_text.startswith("```"):
            lines = raw_text.split("\n")
            raw_text = "\n".join(lines[1:-1] if lines[-1] == "```" else lines[1:])

        result = json.loads(raw_text)
        logger.info("claude_analysis_complete", combinations=len(result.get("combinations", [])))
        return result


claude_service = ClaudeService()
