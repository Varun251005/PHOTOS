"""End-to-end evaluation and threshold calibration runner for Pixora AI Engine."""

from __future__ import annotations

import csv
import json
from pathlib import Path
import resource
import time
import tracemalloc
from typing import Any, Dict, List, Sequence

import cv2
import numpy as np

from src.clustering.cluster_utils import (
    FaceRecord,
    compute_cosine_distance_matrix,
)
from src.clustering.face_clusterer import DbscanConfig, FaceClusterer
from src.detection.scrfd_detector import ScrfdDetector
from src.pipeline.dataset_schema import EvaluationDataset
from src.pipeline.evaluation_metrics import (
    compute_clustering_metrics,
    compute_detection_metrics,
    compute_distance_distributions,
    compute_far_frr_curve,
    match_detections_to_ground_truth,
)
from src.recognition.arcface_recognizer import ArcFaceRecognizer
from src.recognition.face_alignment import align_face


DEFAULT_DISTANCE_THRESHOLDS: tuple[float, ...] = (
    0.10,
    0.20,
    0.30,
    0.35,
    0.40,
    0.45,
    0.50,
    0.55,
    0.60,
    0.70,
    0.80,
)

DEFAULT_DBSCAN_EPS_GRID: tuple[float, ...] = (0.15, 0.25, 0.35, 0.45, 0.55, 0.65, 0.75)
DEFAULT_DBSCAN_MIN_SAMPLES_GRID: tuple[int, ...] = (2, 3)


def run_dataset_evaluation(
    dataset: EvaluationDataset,
    detector: ScrfdDetector,
    recognizer: ArcFaceRecognizer,
    eps_grid: Sequence[float] = DEFAULT_DBSCAN_EPS_GRID,
    min_samples_grid: Sequence[int] = DEFAULT_DBSCAN_MIN_SAMPLES_GRID,
    distance_thresholds: Sequence[float] = DEFAULT_DISTANCE_THRESHOLDS,
    output_dir: str | Path | None = None,
) -> Dict[str, Any]:
    """Run full SCRFD -> alignment -> ArcFace -> DBSCAN sweep on `dataset`."""
    tracemalloc.start()
    t_eval_start = time.perf_counter()

    det_tp = 0
    det_fp = 0
    det_fn = 0

    condition_det_counts: Dict[str, Dict[str, int]] = {}
    det_latencies_ms: List[float] = []
    align_latencies_ms: List[float] = []
    rec_latencies_ms: List[float] = []

    matched_records: List[FaceRecord] = []
    matched_gt_identities: List[str] = []
    matched_conditions: List[tuple[str, ...]] = []

    for entry in dataset.images:
        img_path = dataset.root_dir / entry.image_path
        img_bgr = cv2.imread(str(img_path))
        if img_bgr is None:
            raise FileNotFoundError(f"Evaluation image unreadable: {img_path}")

        detections, det_ms = detector.detect_with_timing(img_bgr)
        det_latencies_ms.append(det_ms)

        det_boxes = [det.bbox for det in detections]
        match = match_detections_to_ground_truth(det_boxes, entry.faces)
        det_tp += match.tp
        det_fp += match.fp
        det_fn += match.fn

        for tag in entry.condition_tags:
            bucket = condition_det_counts.setdefault(tag, {"tp": 0, "fp": 0, "fn": 0})
            bucket["tp"] += match.tp
            bucket["fp"] += match.fp
            bucket["fn"] += match.fn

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
            align_latencies_ms.append((time.perf_counter() - t_a0) * 1000.0)

            emb, rec_ms = recognizer.extract_with_timing(
                aligned.image, color_order="BGR"
            )
            rec_latencies_ms.append(rec_ms)

            matched_records.append(
                FaceRecord(
                    face_id=gt_face.face_id,
                    embedding=emb,
                    source_image=entry.image_path,
                    face_index=det_idx,
                )
            )
            matched_gt_identities.append(gt_face.identity_label)
            matched_conditions.append(entry.condition_tags)

    detection_summary = compute_detection_metrics(det_tp, det_fp, det_fn)
    condition_detection = {
        tag: compute_detection_metrics(vals["tp"], vals["fp"], vals["fn"])
        for tag, vals in sorted(condition_det_counts.items())
    }

    if len(matched_records) < 2:
        raise RuntimeError(
            f"Need at least 2 matched faces for similarity/clustering eval, got {len(matched_records)}."
        )

    dist_matrix = compute_cosine_distance_matrix(
        [r.embedding for r in matched_records],
        require_normalized=True,
    )
    same_dists, diff_dists, dist_summary = compute_distance_distributions(
        dist_matrix, matched_gt_identities
    )
    far_frr_curve = compute_far_frr_curve(
        same_dists, diff_dists, thresholds=distance_thresholds
    )

    sweep_rows: List[Dict[str, Any]] = []
    for min_s in min_samples_grid:
        for eps in eps_grid:
            t_c0 = time.perf_counter()
            cfg = DbscanConfig(
                eps=float(eps),
                min_samples=int(min_s),
                calibration_status="uncalibrated_experimental",
            )
            cluster_res = FaceClusterer(cfg).cluster(matched_records)
            cluster_ms = (time.perf_counter() - t_c0) * 1000.0

            ordered_preds = [
                cluster_res.labels_by_face_id[rec.face_id] for rec in matched_records
            ]
            metrics = compute_clustering_metrics(ordered_preds, matched_gt_identities)
            sweep_rows.append(
                {
                    "eps": float(eps),
                    "min_samples": int(min_s),
                    "calibration_status": cfg.calibration_status,
                    "clustering_latency_ms": round(cluster_ms, 3),
                    **metrics,
                }
            )

    total_eval_ms = (time.perf_counter() - t_eval_start) * 1000.0
    _, peak_py_bytes = tracemalloc.get_traced_memory()
    tracemalloc.stop()
    max_rss_kb = resource.getrusage(resource.RUSAGE_SELF).ru_maxrss

    report: Dict[str, Any] = {
        "status": "uncalibrated_experimental_evaluation",
        "dataset": {
            "name": dataset.dataset_name,
            "version": dataset.version,
            "license_note": dataset.license_note,
            "image_count": len(dataset.images),
            "ground_truth_face_count": sum(len(img.faces) for img in dataset.images),
            "matched_evaluated_faces": len(matched_records),
            "unique_identities": len(set(matched_gt_identities)),
        },
        "detection_metrics": detection_summary,
        "detection_by_condition": condition_detection,
        "distance_distributions": dist_summary,
        "far_frr_curve": far_frr_curve,
        "dbscan_parameter_sweep": sweep_rows,
        "performance": {
            "total_evaluation_ms": round(total_eval_ms, 2),
            "avg_detection_ms": round(float(np.mean(det_latencies_ms)), 2)
            if det_latencies_ms
            else 0.0,
            "avg_alignment_ms": round(float(np.mean(align_latencies_ms)), 3)
            if align_latencies_ms
            else 0.0,
            "avg_recognition_ms": round(float(np.mean(rec_latencies_ms)), 2)
            if rec_latencies_ms
            else 0.0,
            "peak_python_traced_mb": round(peak_py_bytes / (1024.0 * 1024.0), 2),
            "process_max_rss_mb": round(max_rss_kb / 1024.0, 2),
        },
    }

    if output_dir is not None:
        out_path = Path(output_dir)
        out_path.mkdir(parents=True, exist_ok=True)
        (out_path / "evaluation_report.json").write_text(
            json.dumps(report, indent=2),
            encoding="utf-8",
        )
        _write_csv(out_path / "dbscan_sweep.csv", sweep_rows)
        _write_csv(out_path / "far_frr_curve.csv", far_frr_curve)

    return report


def _write_csv(path: Path, rows: Sequence[Dict[str, Any]]) -> None:
    if not rows:
        return
    fieldnames = list(rows[0].keys())
    with path.open("w", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)
