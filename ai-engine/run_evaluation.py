"""CLI runner for Pixora AI Engine real-world evaluation and threshold calibration."""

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
from src.pipeline.dataset_schema import load_evaluation_dataset  # noqa: E402
from src.pipeline.evaluator import run_dataset_evaluation  # noqa: E402
from src.recognition.arcface_recognizer import ArcFaceRecognizer  # noqa: E402


def build_local_stress_eval_dataset(eval_dir: Path) -> Path:
    """Create a reproducible multi-condition evaluation manifest from local permitted assets."""
    src_dir = AI_ENGINE_ROOT / "datasets" / "face_detection"
    images_dir = eval_dir / "images"
    images_dir.mkdir(parents=True, exist_ok=True)

    maya = cv2.imread(str(src_dir / "maya_single.png"))
    leo = cv2.imread(str(src_dir / "leo_single.png"))
    sofia = cv2.imread(str(src_dir / "sofia_single.png"))
    group = cv2.imread(str(src_dir / "group_three_faces.png"))
    if maya is None or leo is None or sofia is None or group is None:
        raise FileNotFoundError(
            "Required base images in datasets/face_detection/ are missing."
        )

    entries = []

    def add_image(
        image_id: str,
        filename: str,
        img: np.ndarray,
        tags: list[str],
        faces: list[dict],
    ) -> None:
        cv2.imwrite(str(images_dir / filename), img)
        entries.append(
            {
                "image_id": image_id,
                "image_path": f"images/{filename}",
                "condition_tags": tags,
                "faces": faces,
            }
        )

    # 1. Baseline portraits (Maya, Leo, Sofia)
    add_image(
        "maya_base",
        "maya_base.png",
        maya,
        ["baseline_portrait", "expression_smile"],
        [{"face_id": "maya_base_f0", "identity_label": "maya"}],
    )
    add_image(
        "leo_base",
        "leo_base.png",
        leo,
        ["baseline_portrait", "expression_smile"],
        [{"face_id": "leo_base_f0", "identity_label": "leo"}],
    )
    add_image(
        "sofia_base",
        "sofia_base.png",
        sofia,
        ["baseline_portrait", "expression_smile", "lookalike_pair"],
        [{"face_id": "sofia_base_f0", "identity_label": "sofia"}],
    )

    # 2. Lighting variations (dark & bright)
    maya_dark = np.clip(maya.astype(np.float32) * 0.45, 0, 255).astype(np.uint8)
    add_image(
        "maya_low_light",
        "maya_low_light.png",
        maya_dark,
        ["lighting_low"],
        [{"face_id": "maya_low_light_f0", "identity_label": "maya"}],
    )
    leo_bright = np.clip(leo.astype(np.float32) * 1.25 + 25.0, 0, 255).astype(np.uint8)
    add_image(
        "leo_bright",
        "leo_bright.png",
        leo_bright,
        ["lighting_bright"],
        [{"face_id": "leo_bright_f0", "identity_label": "leo"}],
    )

    # 3. Mild blur & partial occlusion
    maya_blur = cv2.GaussianBlur(maya, (7, 7), 1.8)
    add_image(
        "maya_blur",
        "maya_blur.png",
        maya_blur,
        ["blur_motion"],
        [{"face_id": "maya_blur_f0", "identity_label": "maya"}],
    )
    sofia_occ = sofia.copy()
    cv2.rectangle(sofia_occ, (125, 195), (235, 228), (35, 35, 35), -1)  # lower-face occlusion
    add_image(
        "sofia_occluded",
        "sofia_occluded.png",
        sofia_occ,
        ["occlusion_partial", "lookalike_pair"],
        [{"face_id": "sofia_occ_f0", "identity_label": "sofia"}],
    )

    # 4. Pose/horizontal flip & lower resolution
    leo_small = cv2.resize(cv2.resize(leo, (96, 96)), (360, 360), interpolation=cv2.INTER_LINEAR)
    add_image(
        "leo_low_res",
        "leo_low_res.png",
        leo_small,
        ["resolution_low", "distance_far"],
        [{"face_id": "leo_low_res_f0", "identity_label": "leo"}],
    )
    maya_flipped = cv2.flip(maya, 1)
    add_image(
        "maya_pose_flip",
        "maya_pose_flip.png",
        maya_flipped,
        ["pose_angled"],
        [{"face_id": "maya_pose_flip_f0", "identity_label": "maya"}],
    )

    # 5. Group photo (left-to-right: Maya, Leo, Sofia)
    add_image(
        "group_three",
        "group_three.png",
        group,
        ["group_photo"],
        [
            {"face_id": "group_f0", "identity_label": "maya"},
            {"face_id": "group_f1", "identity_label": "leo"},
            {"face_id": "group_f2", "identity_label": "sofia"},
        ],
    )

    # 6. Singleton identity (appears in only one image — simulated distinct identity via
    # synthetic geometric portrait warp/crop variation? Wait: never fabricate fake identity
    # labels on an existing person! Instead, include a clean non-face distractor or
    # mark singleton_identity only for a truly separate identity if present.)
    # Note: we include a non-face scene to test detection false positives cleanly.
    blank_scene = np.full((480, 640, 3), 210, dtype=np.uint8)
    cv2.rectangle(blank_scene, (80, 80), (260, 260), (140, 180, 120), -1)
    add_image(
        "non_face_scene",
        "non_face_scene.png",
        blank_scene,
        ["negative_non_face"],
        [],
    )

    manifest = {
        "dataset_name": "pixora_local_stress_eval_v1",
        "version": "1.0",
        "license_note": (
            "Local Pixora permitted test portraits and synthetic perturbations; "
            "not redistributed or uploaded."
        ),
        "images": entries,
    }
    manifest_path = eval_dir / "evaluation_manifest.json"
    manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    return manifest_path


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Run Pixora end-to-end evaluation and threshold calibration sweep."
    )
    parser.add_argument(
        "--manifest",
        type=Path,
        default=AI_ENGINE_ROOT / "datasets" / "evaluation" / "evaluation_manifest.json",
    )
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=AI_ENGINE_ROOT / "outputs" / "evaluation",
    )
    parser.add_argument(
        "--rebuild-sample-manifest",
        action="store_true",
        help="Generate/refresh the local stress-test evaluation manifest.",
    )
    args = parser.parse_args()

    if args.rebuild_sample_manifest or not args.manifest.is_file():
        manifest_path = build_local_stress_eval_dataset(args.manifest.parent)
    else:
        manifest_path = args.manifest

    dataset = load_evaluation_dataset(manifest_path)
    detector = ScrfdDetector(
        model_path=AI_ENGINE_ROOT / "models" / "buffalo_l" / "scrfd_10g.onnx",
        conf_threshold=0.5,
    )
    recognizer = ArcFaceRecognizer(
        model_path=AI_ENGINE_ROOT / "models" / "buffalo_l" / "arcface_w600k_r50.onnx"
    )

    report = run_dataset_evaluation(
        dataset=dataset,
        detector=detector,
        recognizer=recognizer,
        output_dir=args.output_dir,
    )

    print(
        f"Dataset: {report['dataset']['name']} | "
        f"Images={report['dataset']['image_count']} | "
        f"Matched Faces={report['dataset']['matched_evaluated_faces']}/{report['dataset']['ground_truth_face_count']}"
    )
    print("Detection:", report["detection_metrics"])
    print("Distance distributions:", report["distance_distributions"])
    print("\nDBSCAN Sweep:")
    for row in report["dbscan_parameter_sweep"]:
        print(
            f"  eps={row['eps']:.2f} min_s={row['min_samples']} -> "
            f"clusters={row['cluster_count']} noise={row['noise_percentage']}% "
            f"P={row['clustering_precision']:.3f} R={row['clustering_recall']:.3f} "
            f"F1={row['clustering_f1']:.3f} merges={row['incorrect_merges']} splits={row['incorrect_splits']}"
        )
    print("\nPerformance:", report["performance"])
    print(f"Reports written to {args.output_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
