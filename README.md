# TiluxAI — Visualize Before You Lay

An AI-powered tile visualization tool that transforms photos of newly constructed spaces into photorealistic renders showing different tile arrangements on floors and walls.

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                     Flutter App                             │
│        (Android · iOS · Windows · macOS · Linux)            │
└────────────────────────┬────────────────────────────────────┘
                         │ REST + WebSocket
┌────────────────────────▼────────────────────────────────────┐
│                  FastAPI Backend                             │
│  ┌─────────┐  ┌───────┐  ┌──────────┐  ┌────────────────┐  │
│  │ Projects│  │ Tiles │  │Combos API│  │ WebSocket /ws  │  │
│  └────┬────┘  └───┬───┘  └────┬─────┘  └───────┬────────┘  │
│       └───────────┴───────────┘                │            │
│                    │                   ┌────────▼──────────┐│
│            ┌───────▼──────┐            │ Progress Manager  ││
│            │Celery Worker │            └───────────────────┘│
│            └───────┬──────┘                                 │
└────────────────────┼────────────────────────────────────────┘
                     │
         ┌───────────┼────────────┐
         │           │            │
    ┌────▼───┐  ┌────▼────┐  ┌───▼────┐
    │Claude  │  │SAM2 +   │  │ComfyUI │
    │  API   │  │Depth V2 │  │ SDXL   │
    └────────┘  └─────────┘  └────────┘
         │           │            │
    ┌────▼───────────▼────────────▼────┐
    │        MinIO (object storage)    │
    └──────────────────────────────────┘
    ┌──────────────────────────────────┐
    │      PostgreSQL + Redis          │
    └──────────────────────────────────┘
```

---

## Quick Start

### Prerequisites

- Docker + Docker Compose v2
- NVIDIA GPU + nvidia-container-toolkit (for AI generation)
- Anthropic API key
- Flutter 3.x SDK (for frontend development)

### 1. Clone and configure

```bash
git clone <repo-url>
cd TiluxAI/tiluxai-backend

cp .env.example .env
# Edit .env — add your ANTHROPIC_API_KEY
```

### 2. Download AI models

```bash
chmod +x scripts/download_models.sh
./scripts/download_models.sh ./models
```

See [COMFYUI_SETUP.md](../COMFYUI_SETUP.md) for detailed ComfyUI model setup.

### 3. Start backend services

```bash
docker compose up -d postgres redis minio
# Wait ~10 seconds for services to initialize

docker compose up -d fastapi celery-worker celery-flower comfyui
```

### 4. Run database migrations

```bash
docker compose exec fastapi alembic upgrade head
```

### 5. Verify services

| Service | URL |
|---------|-----|
| FastAPI docs | http://localhost:8000/docs |
| Celery Flower | http://localhost:5555 |
| MinIO console | http://localhost:9001 |
| ComfyUI | http://localhost:8188 |

---

## Flutter App Setup

### Prerequisites

- Flutter 3.10+
- Dart 3.0+

### Run

```bash
cd tiluxai-flutter

# Install dependencies
flutter pub get

# Run on your target platform
flutter run --dart-define=API_BASE_URL=http://localhost:8000 --dart-define=WS_BASE_URL=ws://localhost:8000

# Or specify a device
flutter run -d android --dart-define=API_BASE_URL=http://10.0.2.2:8000
flutter run -d windows
flutter run -d macos
```

### Build release

```bash
# Android
flutter build apk --dart-define=API_BASE_URL=https://your-api.com

# iOS
flutter build ios --dart-define=API_BASE_URL=https://your-api.com

# Windows
flutter build windows --dart-define=API_BASE_URL=https://your-api.com
```

---

## How It Works

1. **Upload**: User uploads a room photo + 1–10 tile images via the Flutter app
2. **AI Analysis**: Claude API analyzes the room type, lighting, style, and each tile's color, pattern, material, and compatibility
3. **Surface Segmentation**: SAM2 segments floor and wall regions from the room photo
4. **Depth Estimation**: Depth Anything V2 generates a depth map for ControlNet conditioning
5. **Combination Planning**: Claude generates 8 combination plans ranging from conservative to bold
6. **Render Generation**: ComfyUI + SDXL + ControlNet generates photorealistic renders for each combination (up to 4 in parallel)
7. **Live Updates**: WebSocket pushes real-time progress to the Flutter app as renders complete
8. **Gallery**: User browses, favorites, downloads, and shares the photorealistic renders

---

## API Reference

### Projects

| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | `/api/v1/projects` | Create project |
| GET | `/api/v1/projects` | List projects (paginated) |
| GET | `/api/v1/projects/{id}` | Get project with tiles and combinations |
| DELETE | `/api/v1/projects/{id}` | Delete project |
| POST | `/api/v1/projects/{id}/room-photo` | Upload room photo |
| POST | `/api/v1/projects/{id}/tiles` | Upload tile images (multipart) |
| DELETE | `/api/v1/projects/{id}/tiles/{tile_id}` | Remove a tile |
| POST | `/api/v1/projects/{id}/generate` | Start generation pipeline |
| GET | `/api/v1/projects/{id}/status` | Poll generation status |
| POST | `/api/v1/projects/{id}/generate-more` | Generate 4+ more variations |

### Combinations

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/api/v1/projects/{id}/combinations` | List combinations (filter by mood, favorites) |
| GET | `/api/v1/combinations/{id}` | Get single combination |
| PATCH | `/api/v1/combinations/{id}/favorite` | Toggle favorite |

### WebSocket

```
WS /ws/projects/{project_id}/progress
```

Events received:
```json
{"type": "stage", "message": "Analyzing room geometry..."}
{"type": "combination_progress", "current": 3, "total": 8, "combination_name": "Warm Mediterranean"}
{"type": "combination_ready", "combination_id": "uuid", "render_url": "url"}
{"type": "completed", "total": 8}
{"type": "error", "message": "string"}
```

---

## Environment Variables

| Variable | Description |
|----------|-------------|
| `ANTHROPIC_API_KEY` | Claude API key |
| `DATABASE_URL` | PostgreSQL async connection string |
| `REDIS_URL` | Redis connection string |
| `MINIO_ENDPOINT` | MinIO host:port |
| `MINIO_ACCESS_KEY` | MinIO access key |
| `MINIO_SECRET_KEY` | MinIO secret key |
| `COMFYUI_URL` | ComfyUI base URL |
| `SAM2_CHECKPOINT` | SAM2 model filename |
| `DEPTH_MODEL` | Hugging Face model ID for depth estimation |
| `MAX_CONCURRENT_GENERATIONS` | Parallel render limit (default: 4) |
| `MAX_TILES_PER_PROJECT` | Max tile uploads per project (default: 10) |

---

## Project Structure

```
TiluxAI/
├── tiluxai-backend/          # Python FastAPI backend
│   ├── app/
│   │   ├── main.py           # FastAPI application
│   │   ├── config.py         # Settings (pydantic-settings)
│   │   ├── database.py       # SQLAlchemy async engine
│   │   ├── models/           # SQLAlchemy ORM models
│   │   ├── schemas/          # Pydantic request/response schemas
│   │   ├── routers/          # FastAPI route handlers
│   │   ├── services/         # Business logic services
│   │   │   ├── claude_service.py    # Claude API integration
│   │   │   ├── sam2_service.py      # SAM2 segmentation
│   │   │   ├── depth_service.py     # Depth Anything V2
│   │   │   ├── comfyui_service.py   # ComfyUI workflow runner
│   │   │   ├── pipeline_service.py  # Full generation orchestrator
│   │   │   └── storage_service.py   # MinIO S3 operations
│   │   ├── workers/          # Celery background tasks
│   │   └── websocket/        # WebSocket progress manager
│   ├── alembic/              # Database migrations
│   ├── comfyui_workflow_template.json
│   ├── docker-compose.yml
│   ├── Dockerfile
│   └── requirements.txt
│
├── tiluxai-flutter/          # Flutter cross-platform frontend
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app.dart
│   │   ├── core/
│   │   │   ├── constants/    # Colors, typography, app constants
│   │   │   ├── theme/        # Material 3 dark theme
│   │   │   ├── network/      # Dio API client + endpoints
│   │   │   └── router/       # GoRouter navigation
│   │   ├── features/
│   │   │   ├── projects/     # Projects list screen
│   │   │   ├── new_project/  # Upload + project creation
│   │   │   ├── processing/   # Real-time generation screen
│   │   │   ├── gallery/      # Combination gallery
│   │   │   └── combination_detail/  # Detail + comparison view
│   │   └── shared/widgets/   # Reusable UI components
│   └── pubspec.yaml
│
├── COMFYUI_SETUP.md
└── README.md
```

---

## License

Proprietary — TiluxAI © 2024
