"""CLI runner for SCRFD detection + 5-point alignment + ArcFace embeddings."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys

import cv2
import numpy as np

AI_ENGINE_ROOT = Path(__file__).resolve().parent
if str(AI_ENGINE_ROOT) not in sys.path:
    sys.path.insert(0, str(AI_ENGINE_ROOT))

from src.detection.scrfd_detector import ScrfdDetector  # noqa: E402
from src.recognition.arcface_recognizer import ArcFaceRecognizer  # noqa: E402
from src.recognition.embedding_utils import cosine_similarity  # noqa: E402
from src.recognition.face_alignment import align_faces  # noqa: E402

DEFAULT_TEST_IMAGES = [
    "maya_single.png",
    "leo_single.png",
    "sofia_single.png",
    "group_three_faces.png",
]


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Run Pixora ArcFace embedding generation."
    )
    parser.add_argument(
        "--det-model",
        type=Path,
        default=AI_ENGINE_ROOT / "models" / "buffalo_l" / "scrfd_10g.onnx",
    )
    parser.add_argument(
        "--rec-model",
        type=Path,
        default=AI_ENGINE_ROOT / "models" / "buffalo_l" / "arcface_w600k_r50.onnx",
    )
    parser.add_argument(
        "--input-dir",
        type=Path,
        default=AI_ENGINE_ROOT / "datasets" / "face_detection",
    )
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=AI_ENGINE_ROOT / "outputs" / "embeddings",
    )
    args = parser.parse_args()

    args.output_dir.mkdir(parents=True, exist_ok=True)
    detector = ScrfdDetector(model_path=args.det_model, conf_threshold=0.5)
    recognizer = ArcFaceRecognizer(model_path=args.rec_model)

    records = []
    named_embeddings: dict[str, np.ndarray] = {}

    for image_name in DEFAULT_TEST_IMAGES:
        image_path = args.input_dir / image_name
        img_bgr = cv2.imread(str(image_path))
        if img_bgr is None:
            print(f"Skipping missing/unreadable image: {image_path}")
            continue

        detections = detector.detect(img_bgr)
        aligned_list = align_faces(img_bgr, detections, color_order="BGR")
        if not aligned_list:
            print(f"{image_name}: no aligned faces")
            continue

        crops = [item.image for item in aligned_list]
        if len(crops) == 1:
            emb, latency_ms = recognizer.extract_with_timing(
                crops[0], color_order="BGR"
            )
            batch_embs = emb[None, :]
            mode = "single"
        else:
            batch_embs, latency_ms = recognizer.extract_batch_with_timing(
                crops, color_order="BGR"
            )
            mode = f"batch({len(crops)})"

        print(
            f"{image_name}: {mode} -> shape={batch_embs.shape}, "
            f"latency={latency_ms:.1f} ms"
        )

        for item, emb in zip(aligned_list, batch_embs):
            stem = image_path.stem
            key = f"{stem}_face_{item.face_index}"
            npy_path = args.output_dir / f"{key}.npy"
            np.save(npy_path, emb)
            named_embeddings[key] = emb

            norm = float(np.linalg.norm(emb))
            print(
                f"  -> {npy_path.name}: dim={emb.shape[0]}, "
                f"l2_norm={norm:.6f}"
            )
            records.append(
                {
                    "id": key,
                    "source_image": image_name,
                    "face_index": item.face_index,
                    "embedding_dim": int(emb.shape[0]),
                    "l2_norm": round(norm, 6),
                    "mode": mode,
                    "batch_latency_ms": round(latency_ms, 2),
                    "embedding_file": str(npy_path),
                }
            )

    # Print real cosine similarity comparisons between single portraits and group faces
    similarities = {}
    singles = ["maya_single_face_0", "leo_single_face_0", "sofia_single_face_0"]
    groups = [
        "group_three_faces_face_0",
        "group_three_faces_face_1",
        "group_three_faces_face_2",
    ]
    if all(k in named_embeddings for k in singles + groups):
        print("\nPairwise cosine similarities (singles vs group):")
        for s in singles:
            row = {}
            for g in groups:
                sim = cosine_similarity(named_embeddings[s], named_embeddings[g])
                row[g] = round(sim, 4)
            similarities[s] = row
            print(f"  {s}: {row}")

        print("\nCross-person cosine similarities (singles vs singles):")
        cross = {
            "maya_vs_leo": round(
                cosine_similarity(
                    named_embeddings["maya_single_face_0"],
                    named_embeddings["leo_single_face_0"],
                ),
                4,
            ),
            "maya_vs_sofia": round(
                cosine_similarity(
                    named_embeddings["maya_single_face_0"],
                    named_embeddings["sofia_single_face_0"],
                ),
                4,
            ),
            "leo_vs_sofia": round(
                cosine_similarity(
                    named_embeddings["leo_single_face_0"],
                    named_embeddings["sofia_single_face_0"],
                ),
                4,
            ),
        }
        similarities["cross_person"] = cross
        print(f"  {cross}")

    meta_path = args.output_dir / "embeddings_metadata.json"
    meta_path.write_text(
        json.dumps({"embeddings": records, "similarities": similarities}, indent=2),
        encoding="utf-8",
    )
    print(f"\nSaved embedding metadata to {meta_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
