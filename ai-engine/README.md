# Pixora AI Engine

Isolated Python workspace for developing, benchmarking, and validating Pixora's on-device face-recognition pipeline before integrating it into the Flutter application (`/home/jod/projects/PHOTO/mobile`).

## Purpose

- Prototype and test face detection, alignment, embedding extraction, similarity scoring, and identity clustering offline.
- Validate ONNX model behavior, thresholds, and output shapes prior to mobile deployment.
- Keep experimental Python tooling, local datasets, and model binaries cleanly separated from the Flutter app.

## Planned Face-Recognition Architecture

1. **Face detection – SCRFD**: Detect face bounding boxes and facial landmarks in local photos.
2. **Face alignment**: Normalize and warp detected face crops using landmark coordinates.
3. **Face recognition – ArcFace**: Generate fixed-length face embeddings from aligned face crops.
4. **Face similarity – Cosine similarity**: Compare normalized embeddings to measure facial similarity.
5. **Face clustering – DBSCAN**: Group similar face embeddings into person clusters and unconfirmed candidates.

## Python Environment Setup

This workspace uses an isolated **Python 3.12** virtual environment (`.venv/`) to ensure compatibility with ONNX and computer-vision packages.

```bash
cd ai-engine
source .venv/bin/activate
```

Dependencies will be declared in `requirements.txt` and installed in the next stage (`pip install -r requirements.txt`).

## Directory Structure

```text
ai-engine/
├── models/           # ONNX model files (e.g., SCRFD, ArcFace) — ignored by Git
├── src/
│   ├── detection/    # Face detection implementation
│   ├── recognition/  # Face alignment and embedding generation
│   ├── clustering/   # Cosine similarity and DBSCAN implementation
│   └── pipeline/     # Complete face-recognition workflow
├── tests/            # Unit and integration tests
├── datasets/         # Local test images — contents ignored by Git
├── outputs/          # Generated embeddings, detection results, and experiment outputs — ignored by Git
├── notebooks/        # Optional AI experiments
├── requirements.txt  # Python dependencies
└── README.md
```

## Future Flutter Integration

Validated ONNX models (`SCRFD` and `ArcFace`) and threshold parameters from this workspace will be integrated into the Flutter application (`/home/jod/projects/PHOTO/mobile`) using **ONNX Runtime Mobile** for private, on-device inference, populating Pixora's existing local `People`, `DetectedFaces`, and `FaceRecognitionResults` SQLite (`Drift`) tables.

> **Licensing Notice:** Pretrained model licensing (such as SCRFD, ArcFace, and InsightFace weights) **must be verified before commercial distribution**.
