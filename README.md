# Pixora

**Pixora** is a privacy-first, on-device AI photo organizer built with Flutter and an offline Python AI evaluation engine. All face detection, face alignment, embedding generation, and People album organization run locally on the user's device with zero cloud uploads.

---

## Core Features

- **On-Device Photo Import & Deduplication:** Import photos from the device gallery or local files/folders, generate local thumbnails, and store photo metadata in SQLite via Drift.
- **On-Device Face Detection & Embeddings (ONNX Runtime):**
  - **SCRFD (`scrfd_10g.onnx`)** detects faces and 5-point facial landmarks.
  - **ArcFace (`arcface_w600k_r50.onnx`)** computes 512-dimensional unit L2-normalized embeddings from 112×112 similarity-aligned crops.
  - Sequential background isolate execution (`PersistentAiWorker`) with cooperative cancellation and per-photo state recovery (`PhotoAiStates`).
- **Calibrated Identity Matching & Review Workflow:**
  - `CosineIdentityMatcher` compares query embeddings against confirmed `People` centroids while separating candidate scoring, suggestion eligibility (`suggestionSimilarityThreshold`), and automatic confirmation (`allowAutoConfirm`, `autoConfirmSimilarityThreshold`, `autoConfirmMargin`).
  - **Review Queue (`Who's this?` / `Meet a familiar face`):** Separates suggested matches, unidentified faces, and processing failures, with support for confirming (`user_confirmed`), reassigning, marking as unidentified, dismissing, and viewing full-photo context.
  - Production thresholds and `commercialLicenseVerified` remain conservatively disabled (`null` / `false`) until an external 50+ identity calibration dataset is evaluated.
- **Shared Full-Screen Photo Viewer:** Unified swipeable photo viewer across **People albums**, **Recently Added**, and **Search**, with pinch-to-zoom, pan, double-tap zoom reset, position indicator, favorites, and separate **Remove from Pixora** vs. **Delete original from device** actions.
- **Global Typography & Theme:** Pixora yellow/cream palette (`#FFC801`, `#FFFDF6`, `#FFF1B8`) with bundled **JetBrains Mono** typography across light and dark themes.

---

## Repository Structure

```text
PHOTO/
├── mobile/          # Flutter mobile application (Drift SQLite, Riverpod, GoRouter, flutter_onnxruntime)
│   ├── lib/
│   │   ├── core/        # Database schema/migrations, theme, constants, utilities
│   │   ├── features/    # face_recognition, gallery, people, photo_import, search, settings, profile, onboarding
│   │   ├── routing/     # GoRouter routes & profile guards
│   │   └── shared/      # Reusable UI components & local/photo media widgets
│   ├── assets/      # Bundled JetBrains Mono fonts & image assets
│   └── test/        # Unit, widget, and end-to-end integration tests
└── ai-engine/       # Python ONNX validation, alignment, clustering, and calibration evaluation suite
    ├── src/
    └── tests/
```

---

## Development & Verification

### Mobile App (`/home/jod/projects/PHOTO/mobile`)

```bash
flutter analyze
flutter test -r expanded
flutter build apk --debug --target-platform android-arm64
```

**Developer debug threshold overrides (debug builds only):**

```bash
flutter build apk --debug --target-platform android-arm64 \
  --dart-define=PIXORA_DEBUG_SUGGESTION_THRESHOLD=<value>
```

> **Note:** ONNX model weights (`scrfd_10g.onnx`, `arcface_w600k_r50.onnx`) are intentionally excluded from APK bundling and Git history; in developer evaluations they are provisioned locally to the app support `pixora_models/` directory.

### AI Engine (`/home/jod/projects/PHOTO/ai-engine`)

```bash
.venv/bin/python -m unittest discover -s tests -v
```
