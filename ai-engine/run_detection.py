"""CLI runner for SCRFD face detection on `datasets/face_detection/`."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys

import cv2

AI_ENGINE_ROOT = Path(__file__).resolve().parent
if str(AI_ENGINE_ROOT) not in sys.path:
    sys.path.insert(0, str(AI_ENGINE_ROOT))

from src.detection.scrfd_detector import ScrfdDetector  # noqa: E402

IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp", ".bmp"}


def main() -> int:
    parser = argparse.ArgumentParser(description="Run Pixora SCRFD face detection.")
    parser.add_argument(
        "--model",
        type=Path,
        default=AI_ENGINE_ROOT / "models" / "buffalo_l" / "scrfd_10g.onnx",
    )
    parser.add_argument(
        "--input-dir",
        type=Path,
        default=AI_ENGINE_ROOT / "datasets" / "face_detection",
    )
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=AI_ENGINE_ROOT / "outputs" / "face_detection",
    )
    parser.add_argument("--conf", type=float, default=0.5)
    parser.add_argument("--nms", type=float, default=0.4)
    args = parser.parse_args()

    if not args.input_dir.is_dir():
        print(f"Input directory does not exist: {args.input_dir}")
        return 1

    images = sorted(
        p
        for p in args.input_dir.iterdir()
        if p.is_file() and p.suffix.lower() in IMAGE_EXTENSIONS
    )
    if not images:
        print(f"No images found in {args.input_dir}")
        return 1

    args.output_dir.mkdir(parents=True, exist_ok=True)
    detector = ScrfdDetector(
        model_path=args.model,
        conf_threshold=args.conf,
        nms_threshold=args.nms,
    )

    summary = []
    for image_path in images:
        img = cv2.imread(str(image_path))
        if img is None:
            print(f"Skipping unreadable image: {image_path.name}")
            continue

        detections, latency_ms = detector.detect_with_timing(img)
        annotated = detector.draw_detections(img, detections)
        out_image = args.output_dir / f"annotated_{image_path.name}"
        cv2.imwrite(str(out_image), annotated)

        print(
            f"{image_path.name} ({img.shape[1]}x{img.shape[0]}): "
            f"{len(detections)} face(s) in {latency_ms:.1f} ms -> {out_image.name}"
        )
        for i, det in enumerate(detections, start=1):
            print(
                f"  Face #{i}: score={det.score:.4f}, "
                f"bbox={[round(float(v), 1) for v in det.bbox]}"
            )

        summary.append(
            {
                "image": image_path.name,
                "width": int(img.shape[1]),
                "height": int(img.shape[0]),
                "latency_ms": round(latency_ms, 2),
                "faces": [
                    {
                        "score": round(det.score, 4),
                        "bbox": [round(float(v), 2) for v in det.bbox],
                        "landmarks": [
                            [round(float(x), 2), round(float(y), 2)]
                            for x, y in det.landmarks
                        ],
                    }
                    for det in detections
                ],
                "annotated_output": str(out_image),
            }
        )

    summary_path = args.output_dir / "detections_summary.json"
    summary_path.write_text(json.dumps(summary, indent=2), encoding="utf-8")
    print(f"Saved detection summary to {summary_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
