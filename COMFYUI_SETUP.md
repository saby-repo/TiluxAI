# ComfyUI Setup Guide for TiluxAI

This guide explains how to configure ComfyUI and download the required model files.

---

## Prerequisites

- NVIDIA GPU with at least 8 GB VRAM (12 GB+ recommended)
- CUDA 12.x drivers installed
- Docker with NVIDIA Container Toolkit
- ~30 GB free disk space for all models

---

## Directory Structure

Before running `docker compose up`, create these directories at the repo root:

```bash
mkdir -p comfyui_models/{checkpoints,controlnet,vae,clip,loras}
mkdir -p comfyui_workflows
```

---

## Required Models

### 1. SDXL Base Checkpoint — DreamShaper XL

Place in `comfyui_models/checkpoints/dreamshaper_xl.safetensors`

**Download:**
```bash
# CivitAI (requires account)
# https://civitai.com/models/112902/dreamshaper-xl

# Or alternative — Juggernaut XL (open weights):
wget -O comfyui_models/checkpoints/dreamshaper_xl.safetensors \
  "https://huggingface.co/RunDiffusion/Juggernaut-XL-v9/resolve/main/Juggernaut-XL_v9_RunDiffusionPhoto_v2.safetensors"
```

---

### 2. ControlNet Depth SDXL

Place in `comfyui_models/controlnet/controlnet_depth_sdxl.safetensors`

```bash
wget -O comfyui_models/controlnet/controlnet_depth_sdxl.safetensors \
  "https://huggingface.co/diffusers/controlnet-depth-sdxl-1.0/resolve/main/diffusion_pytorch_model.fp16.safetensors"
```

---

### 3. ControlNet Inpainting SDXL

Place in `comfyui_models/controlnet/controlnet_inpainting_sdxl.safetensors`

```bash
wget -O comfyui_models/controlnet/controlnet_inpainting_sdxl.safetensors \
  "https://huggingface.co/diffusers/stable-diffusion-xl-1.0-inpainting-0.1/resolve/main/unet/diffusion_pytorch_model.fp16.safetensors"
```

---

### 4. ControlNet Tile SDXL

Place in `comfyui_models/controlnet/controlnet_tile_sdxl.safetensors`

```bash
wget -O comfyui_models/controlnet/controlnet_tile_sdxl.safetensors \
  "https://huggingface.co/xinsir/controlnet-tile-sdxl-1.0/resolve/main/diffusion_pytorch_model.safetensors"
```

---

### 5. SDXL VAE

Place in `comfyui_models/vae/sdxl_vae.safetensors`

```bash
wget -O comfyui_models/vae/sdxl_vae.safetensors \
  "https://huggingface.co/stabilityai/sdxl-vae/resolve/main/sdxl_vae.safetensors"
```

---

## Automated Download Script

Run the provided script to download SAM2 and Depth Anything V2:

```bash
cd tiluxai-backend
chmod +x scripts/download_models.sh
./scripts/download_models.sh ./models
```

---

## Verify ComfyUI Is Ready

1. Start services: `docker compose up comfyui`
2. Open http://localhost:8188 in your browser
3. You should see the ComfyUI canvas
4. Check that all models appear in the model dropdowns

---

## GPU Memory Requirements

| Component | Min VRAM |
|-----------|----------|
| SDXL Base | 6 GB |
| ControlNet Depth | +1 GB |
| ControlNet Inpainting | +1 GB |
| ControlNet Tile | +1 GB |
| **Total recommended** | **12 GB** |

For 8 GB cards: use `--lowvram` flag by adding to ComfyUI command in `docker-compose.yml`:
```yaml
command: python main.py --listen 0.0.0.0 --port 8188 --lowvram
```

---

## Troubleshooting

- **Out of memory**: Enable `--lowvram` or `--medvram` in ComfyUI command
- **Model not found**: Double-check file paths and names match exactly
- **CUDA not available**: Ensure `nvidia-container-toolkit` is installed and `docker info | grep Runtime` shows `nvidia`
