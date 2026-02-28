#!/usr/bin/env bash
# Download AI models for TiluxAI backend
set -euo pipefail

MODELS_DIR="${1:-./models}"

echo "=== TiluxAI Model Download Script ==="
echo "Target directory: $MODELS_DIR"

mkdir -p "$MODELS_DIR/sam2"

# ────────────────────────────────────────────────────────────────
# SAM2 (Meta Segment Anything Model 2)
# ────────────────────────────────────────────────────────────────
echo ""
echo "Downloading SAM2 checkpoint (sam2_hiera_large)..."

SAM2_URL="https://dl.fbaipublicfiles.com/segment_anything_2/072824/sam2_hiera_large.pt"
SAM2_DEST="$MODELS_DIR/sam2/sam2_hiera_large.pt"

if [ -f "$SAM2_DEST" ]; then
    echo "  [SKIP] $SAM2_DEST already exists"
else
    curl -L --progress-bar -o "$SAM2_DEST" "$SAM2_URL"
    echo "  [OK] SAM2 checkpoint downloaded"
fi

# ────────────────────────────────────────────────────────────────
# Depth Anything V2 (via Hugging Face hub)
# ────────────────────────────────────────────────────────────────
echo ""
echo "Downloading Depth Anything V2 from Hugging Face..."

if python3 -c "from huggingface_hub import snapshot_download; snapshot_download('depth-anything/Depth-Anything-V2-Large-hf', local_dir='$MODELS_DIR/depth_anything_v2')" 2>&1; then
    echo "  [OK] Depth Anything V2 downloaded"
else
    echo "  [WARN] Could not download via huggingface_hub. Install with: pip install huggingface-hub"
fi

# ────────────────────────────────────────────────────────────────
# ComfyUI Model Downloads
# ────────────────────────────────────────────────────────────────
echo ""
echo "=== ComfyUI Models ==="
echo "Download the following models manually and place in ./comfyui_models/:"
echo ""
echo "  checkpoints/ :"
echo "    - dreamshaper_xl.safetensors"
echo "      URL: https://civitai.com/api/download/models/351306"
echo ""
echo "  controlnet/ :"
echo "    - controlnet_depth_sdxl.safetensors"
echo "      URL: https://huggingface.co/diffusers/controlnet-depth-sdxl-1.0/resolve/main/diffusion_pytorch_model.fp16.safetensors"
echo ""
echo "    - controlnet_inpainting_sdxl.safetensors"
echo "      URL: https://huggingface.co/diffusers/stable-diffusion-xl-1.0-inpainting-0.1/resolve/main/unet/diffusion_pytorch_model.fp16.safetensors"
echo ""
echo "    - controlnet_tile_sdxl.safetensors"
echo "      URL: https://huggingface.co/xinsir/controlnet-tile-sdxl-1.0/resolve/main/diffusion_pytorch_model.safetensors"
echo ""
echo "  vae/ :"
echo "    - sdxl_vae.safetensors"
echo "      URL: https://huggingface.co/stabilityai/sdxl-vae/resolve/main/sdxl_vae.safetensors"
echo ""
echo "=== Done ==="
