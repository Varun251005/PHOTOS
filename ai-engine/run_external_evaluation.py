"""CLI runner for external 50+ identity dev-calibration & held-out evaluation."""

from __future__ import annotations

import argparse
import csv
import json
from pathlib import Path
import resource
import sys
import time
import tracemalloc
from typing import Any, Dict, List, Sequence, Tuple

import cv2
import numpy as np

AI_ENGINE_ROOT = Path(__file__).resolve().parent
if str(AI_ENGINE_ROOT) not in sys.path:
    sys.path.insert(0, str(AI_ENGINE_ROOT))

from src.clustering.cluster_utils import FaceRecord  # noqa: E402
from src.detection.scrfd_detector import ScrfdDetector  # noqa: E402
from src.pipeline.calibration import (  # noqa: E402
    calibrate_on_embeddings,
    evaluate_held_out_embeddings,
)
from src.pipeline.dataset_schema import (  # noqa: E402
    EvaluationDataset,
    load_evaluation_dataset,
)
from src.pipeline.dataset_splitter import (  # noqa: E402
    build_manifest_from_identity_folders,
    split_dataset_by_identity,
)
from src.pipeline.evaluation_metrics import (  # noqa: E402
    compute_detection_metrics,
    match_detections_to_ground_truth,
)
from src.recognition.arcface_recognizer import ArcFaceRecognizer  # noqa: E402
from src.recognition.face_alignment import align_face  # noqa: E402


def _extract_split_features(
    dataset: EvaluationDataset,
    detector: ScrfdDetector,
    recognizer: ArcFaceRecognizer,
) -> Tuple[
    List[FaceRecord],
    List[str],
    List[Tuple[str, ...]],
    Dict[str, Any],
    Dict[str, Dict[str, Any]],
    Dict[str, float],
]:
    det_tp = 0
    det_fp = 0
    det_fn = 0
    cond_counts: Dict[str, Dict[str, int]] = {}
    det_ms_list: List[float] = []
    align_ms_list: List[float] = []
    rec_ms_list: List[float] = []

    records: List[FaceRecord] = []
    gt_identities: List[str] = []
    face_conditions: List[Tuple[str, ...]] = []

    for entry in dataset.images:
        img_path = dataset.root_dir / entry.image_path
        img_bgr = cv2.imread(str(img_path))
        if img_bgr is None:
            raise FileNotFoundError(f"Unreadable image: {img_path}")

        detections, det_ms = detector.detect_with_timing(img_bgr)
        det_ms_list.append(det_ms)

        match = match_detections_to_ground_truth(
            [d.bbox for d in detections], entry.faces
        )
        det_tp += match.tp
        det_fp += match.fp
        det_fn += match.fn

        for tag in entry.condition_tags:
            b = cond_counts.setdefault(tag, {"tp": 0, "fp": 0, "fn": 0})
            b["tp"] += match.tp
            b["fp"] += match.fp
            b["fn"] += match.fn

        for det_idx, gt_face in match.matched_pairs:
            det = detections[det_idx]
            t_a0 = time.perf_counter()
            try:
                aligned = align_face(
                    img_bgr,
                    det.landmarks,
                    color_order="BGR",
                    face_index=det_idx,
                    detection=det,
                )
            except ValueError:
                continue
            align_ms_list.append((time.perf_counter() - t_a0) * 1000.0)

            emb, rec_ms = recognizer.extract_with_timing(
                aligned.image, color_order="BGR"
            )
            rec_ms_list.append(rec_ms)

            records.append(
                FaceRecord(
                    face_id=gt_face.face_id,
                    embedding=emb,
                    source_image=entry.image_path,
                    face_index=det_idx,
                )
            )
            gt_identities.append(gt_face.identity_label)
            face_conditions.append(entry.condition_tags)

    det_metrics = compute_detection_metrics(det_tp, det_fp, det_fn)
    det_by_cond = {
        tag: compute_detection_metrics(v["tp"], v["fp"], v["fn"])
        for tag, v in sorted(cond_counts.items())
    }
    timings = {
        "avg_detection_ms": round(float(np.mean(det_ms_list)), 2) if det_ms_list else 0.0,
        "avg_alignment_ms": round(float(np.mean(align_ms_list)), 3) if align_ms_list else 0.0,
        "avg_recognition_ms": round(float(np.mean(rec_ms_list)), 2) if rec_ms_list else 0.0,
    }
    return records, gt_identities, face_conditions, det_metrics, det_by_cond, timings


def _write_csv(path: Path, rows: Sequence[Dict[str, Any]]) -> None:
    if not rows:
        return
    with path.open("w", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=list(rows[0].keys()))
        writer.writeheader()
        writer.writerows(rows)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Run Pixora external dataset dev calibration and held-out evaluation."
    )
    parser.add_argument("--manifest", type=Path, default=None)
    parser.add_argument("--identity-dir", type=Path, default=None)
    parser.add_argument("--dataset-name", type=str, default="external_eval")
    parser.add_argument(
        "--license-note",
        type=str,
        default="",
        help="Required when loading from --identity-dir.",
    )
    parser.add_argument("--dev-ratio", type=float, default=0.5)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--max-far", type=float, default=0.02)
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=AI_ENGINE_ROOT / "outputs" / "external_evaluation",
    )
    args = parser.parse_args()

    if args.manifest is None and args.identity_dir is None:
        parser.error("Provide either --manifest <path> or --identity-dir <path>.")

    if args.manifest is not None:
        dataset = load_evaluation_dataset(args.manifest)
    else:
        if not args.license_note.strip():
            parser.error("--license-note is required when using --identity-dir.")
        dataset = build_manifest_from_identity_folders(
            root_dir=args.identity_dir,
            dataset_name=args.dataset_name,
            license_note=args.license_note,
            output_manifest_path=args.output_dir / "generated_manifest.json",
        )

    split = split_dataset_by_identity(
        dataset, dev_ratio=args.dev_ratio, seed=args.seed
    )

    tracemalloc.start()
    t0 = time.perf_counter()

    detector = ScrfdDetector(
        model_path=AI_ENGINE_ROOT / "models" / "buffalo_l" / "scrfd_10g.onnx",
        conf_threshold=0.5,
    )
    recognizer = ArcFaceRecognizer(
        model_path=AI_ENGINE_ROOT / "models" / "buffalo_l" / "arcface_w600k_r50.onnx"
    )

    dev_recs, dev_ids, _, dev_det, dev_det_cond, dev_timings = _extract_split_features(
        split.dev, detector, recognizer
    )
    operating_point, dev_cal_report = calibrate_on_embeddings(
        dev_recs, dev_ids, max_target_far=args.max_far
    )

    held_recs, held_ids, held_conds, held_det, held_det_cond, held_timings = (
        _extract_split_features(split.held_out, detector, recognizer)
    )
    held_eval_report = evaluate_held_out_embeddings(
        held_recs,
        held_ids,
        operating_point=operating_point,
        face_conditions=held_conds,
    )

    total_ms = (time.perf_counter() - t0) * 1000.0
    _, peak_py_bytes = tracemalloc.get_traced_memory()
    tracemalloc.stop()
    max_rss_mb = resource.getrusage(resource.RUSAGE_SELF).ru_maxrss / 1024.0

    args.output_dir.mkdir(parents=True, exist_ok=True)
    dev_full = {
        "dataset": {
            "name": split.dev.dataset_name,
            "license_note": split.dev.license_note,
            "identities": len(split.dev_identities),
            "images": len(split.dev.images),
            "matched_faces": len(dev_recs),
            "seed": split.seed,
        },
        "detection_metrics": dev_det,
        "detection_by_condition": dev_det_cond,
        "timings_ms": dev_timings,
        **dev_cal_report,
    }
    held_full = {
        "dataset": {
            "name": split.held_out.dataset_name,
            "license_note": split.held_out.license_note,
            "identities": len(split.held_out_identities),
            "images": len(split.held_out.images),
            "matched_faces": len(held_recs),
            "seed": split.seed,
        },
        "detection_metrics": held_det,
        "detection_by_condition": held_det_cond,
        "timings_ms": held_timings,
        "runtime_ms": round(total_ms, 2),
        "peak_python_traced_mb": round(peak_py_bytes / (1024.0 * 1024.0), 2),
        "process_max_rss_mb": round(max_rss_mb, 2),
        **held_eval_report,
    }

    (args.output_dir / "dev_calibration_report.json").write_text(
        json.dumps(dev_full, indent=2), encoding="utf-8"
    )
    (args.output_dir / "held_out_evaluation_report.json").write_text(
        json.dumps(held_full, indent=2), encoding="utf-8"
    )
    _write_csv(args.output_dir / "dev_dbscan_sweep.csv", dev_cal_report["dbscan_sweep"])
    _write_csv(args.output_dir / "dev_far_frr_curve.csv", dev_cal_report["far_frr_curve"])

    print("Dev-calibrated operating point:", dev_cal_report["selected_operating_point"])
    print("Held-out verification:", held_eval_report["verification_metrics"])
    print("Held-out clustering:", held_eval_report["clustering_metrics"])
    print(f"Reports saved to {args.output_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
