"""CLI runner for SCRFD detection + 5-point ArcFace facial alignment."""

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
from src.recognition.face_alignment import align_faces  # noqa: E402

DEFAULT_TEST_IMAGES = [
    "maya_single.png",
    "leo_single.png",
    "sofia_single.png",
    "group_three_faces.png",
]


def main() -> int:
    parser = argparse.ArgumentParser(description="Run Pixora 5-point face alignment.")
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
        default=AI_ENGINE_ROOT / "outputs" / "aligned_faces",
    )
    parser.add_argument("--conf", type=float, default=0.5)
    args = parser.parse_args()

    args.output_dir.mkdir(parents=True, exist_ok=True)
    detector = ScrfdDetector(model_path=args.model, conf_threshold=args.conf)

    summary = []
    for image_name in DEFAULT_TEST_IMAGES:
        image_path = args.input_dir / image_name
        img_bgr = cv2.imread(str(image_path))
        if img_bgr is None:
            print(f"Skipping missing/unreadable image: {image_path}")
            continue

        detections = detector.detect(img_bgr)
        aligned_list = align_faces(img_bgr, detections, color_order="BGR")

        print(
            f"{image_name}: detected {len(detections)} face(s), "
            f"aligned {len(aligned_list)} crop(s)"
        )
        for item in aligned_list:
            out_name = f"{image_path.stem}_face_{item.face_index}.png"
            out_path = args.output_dir / out_name
            cv2.imwrite(str(out_path), item.image)
            print(
                f"  -> {out_name} shape={item.image.shape} "
                f"color_order={item.color_order}"
            )
            summary.append(
                {
                    "source_image": image_name,
                    "face_index": item.face_index,
                    "output_file": str(out_path),
                    "shape": list(item.image.shape),
                    "color_order": item.color_order,
                    "transformed_landmarks": [
                        [round(float(x), 2), round(float(y), 2)]
                        for x, y in item.transformed_landmarks
                    ],
                }
            )

    summary_path = args.output_dir / "alignment_summary.json"
    summary_path.write_text(json.dumps(summary, indent=2), encoding="utf-8")
    print(f"Saved alignment summary to {summary_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
