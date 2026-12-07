"""Reusable evaluation metrics for detection, verification (FAR/FRR), and clustering."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Any, Dict, List, Sequence, Tuple

import numpy as np

from src.pipeline.dataset_schema import EvaluationFaceAnnotation


@dataclass(frozen=True, slots=True)
class DetectionMatchResult:
    """Per-image matching between predicted detections and ground-truth faces."""

    matched_pairs: Tuple[Tuple[int, EvaluationFaceAnnotation], ...]  # (det_idx, gt_face)
    tp: int
    fp: int
    fn: int


def compute_iou(
    box_a: Sequence[float],
    box_b: Sequence[float],
) -> float:
    """Compute Intersection-over-Union between two `[x1, y1, x2, y2]` boxes."""
    ax1, ay1, ax2, ay2 = [float(v) for v in box_a]
    bx1, by1, bx2, by2 = [float(v) for v in box_b]

    ix1 = max(ax1, bx1)
    iy1 = max(ay1, by1)
    ix2 = min(ax2, bx2)
    iy2 = min(ay2, by2)

    iw = max(0.0, ix2 - ix1)
    ih = max(0.0, iy2 - iy1)
    inter = iw * ih
    if inter <= 0.0:
        return 0.0

    area_a = max(0.0, ax2 - ax1) * max(0.0, ay2 - ay1)
    area_b = max(0.0, bx2 - bx1) * max(0.0, by2 - by1)
    union = area_a + area_b - inter
    return inter / union if union > 0.0 else 0.0


def match_detections_to_ground_truth(
    detected_boxes: Sequence[Sequence[float]],
    gt_faces: Sequence[EvaluationFaceAnnotation],
    iou_threshold: float = 0.3,
) -> DetectionMatchResult:
    """Match predicted `[x1, y1, x2, y2]` boxes to ground-truth face annotations."""
    num_det = len(detected_boxes)
    num_gt = len(gt_faces)

    if num_det == 0 or num_gt == 0:
        return DetectionMatchResult(
            matched_pairs=(),
            tp=0,
            fp=num_det,
            fn=num_gt,
        )

    has_all_bboxes = all(f.bbox is not None for f in gt_faces)
    matched: List[Tuple[int, EvaluationFaceAnnotation]] = []

    if has_all_bboxes:
        candidates: List[Tuple[float, int, int]] = []
        for d_idx, d_box in enumerate(detected_boxes):
            for g_idx, gt in enumerate(gt_faces):
                iou = compute_iou(d_box, gt.bbox)  # type: ignore[arg-type]
                if iou >= iou_threshold:
                    candidates.append((iou, d_idx, g_idx))
        candidates.sort(reverse=True, key=lambda x: x[0])

        used_det = set()
        used_gt = set()
        for _, d_idx, g_idx in candidates:
            if d_idx not in used_det and g_idx not in used_gt:
                used_det.add(d_idx)
                used_gt.add(g_idx)
                matched.append((d_idx, gt_faces[g_idx]))
    else:
        # Fallback when bboxes are omitted: match left-to-right if counts match,
        # or top-1 when single GT face is present.
        order = sorted(range(num_det), key=lambda idx: float(detected_boxes[idx][0]))
        pair_count = min(num_det, num_gt)
        for k in range(pair_count):
            matched.append((order[k], gt_faces[k]))

    tp = len(matched)
    fp = num_det - tp
    fn = num_gt - tp
    return DetectionMatchResult(
        matched_pairs=tuple(matched),
        tp=tp,
        fp=fp,
        fn=fn,
    )


def compute_detection_metrics(tp: int, fp: int, fn: int) -> Dict[str, Any]:
    """Compute detection precision, recall, and F1 score."""
    precision = tp / (tp + fp) if (tp + fp) > 0 else 0.0
    recall = tp / (tp + fn) if (tp + fn) > 0 else 0.0
    f1 = (
        2.0 * precision * recall / (precision + recall)
        if (precision + recall) > 0.0
        else 0.0
    )
    return {
        "tp": tp,
        "fp": fp,
        "fn": fn,
        "precision": round(precision, 6),
        "recall": round(recall, 6),
        "f1": round(f1, 6),
    }


def _summarize_values(values: Sequence[float]) -> Dict[str, Any]:
    if not values:
        return {"count": 0}
    arr = np.asarray(values, dtype=np.float64)
    return {
        "count": int(arr.size),
        "min": round(float(np.min(arr)), 6),
        "p5": round(float(np.percentile(arr, 5)), 6),
        "p50": round(float(np.percentile(arr, 50)), 6),
        "p95": round(float(np.percentile(arr, 95)), 6),
        "p99": round(float(np.percentile(arr, 99)), 6),
        "max": round(float(np.max(arr)), 6),
        "mean": round(float(np.mean(arr)), 6),
        "std": round(float(np.std(arr)), 6),
    }


def compute_distance_distributions(
    distance_matrix: np.ndarray,
    identity_labels: Sequence[str],
) -> Tuple[List[float], List[float], Dict[str, Any]]:
    """Extract same-person and different-person cosine-distance distributions."""
    n = len(identity_labels)
    if distance_matrix.shape != (n, n):
        raise ValueError(
            f"Distance matrix shape {distance_matrix.shape} does not match {n} labels."
        )

    same_dists: List[float] = []
    diff_dists: List[float] = []
    for i in range(n):
        for j in range(i + 1, n):
            d = float(distance_matrix[i, j])
            if identity_labels[i] == identity_labels[j]:
                same_dists.append(d)
            else:
                diff_dists.append(d)

    summary: Dict[str, Any] = {
        "same_person_distance": _summarize_values(same_dists),
        "different_person_distance": _summarize_values(diff_dists),
    }
    if same_dists and diff_dists:
        summary["distance_margin"] = round(min(diff_dists) - max(same_dists), 6)
    return same_dists, diff_dists, summary


def compute_far_frr_curve(
    same_distances: Sequence[float],
    diff_distances: Sequence[float],
    thresholds: Sequence[float],
) -> List[Dict[str, Any]]:
    """Compute FAR and FRR across candidate cosine-distance acceptance thresholds.

    A pair is accepted as the same person when `cosine_distance <= threshold`.
    """
    rows: List[Dict[str, Any]] = []
    total_same = len(same_distances)
    total_diff = len(diff_distances)

    for thr in thresholds:
        false_rejects = sum(1 for d in same_distances if d > thr)
        false_accepts = sum(1 for d in diff_distances if d <= thr)

        frr = false_rejects / total_same if total_same > 0 else 0.0
        far = false_accepts / total_diff if total_diff > 0 else 0.0
        rows.append(
            {
                "distance_threshold": round(float(thr), 4),
                "equivalent_similarity_min": round(1.0 - float(thr), 4),
                "false_accepts": false_accepts,
                "false_rejects": false_rejects,
                "far": round(far, 6),
                "frr": round(frr, 6),
                "tar": round(1.0 - frr, 6),
            }
        )
    return rows


def compute_clustering_metrics(
    predicted_labels: Sequence[int],
    gt_identities: Sequence[str],
) -> Dict[str, Any]:
    """Compute pairwise clustering precision/recall/F1, merges, splits, and noise%."""
    n = len(predicted_labels)
    if n != len(gt_identities):
        raise ValueError("predicted_labels and gt_identities must have equal length.")
    if n == 0:
        raise ValueError("Cannot evaluate empty clustering predictions.")

    tp = 0
    fp = 0
    fn = 0
    for i in range(n):
        for j in range(i + 1, n):
            pred_same = predicted_labels[i] >= 0 and predicted_labels[i] == predicted_labels[j]
            gt_same = gt_identities[i] == gt_identities[j]
            if pred_same and gt_same:
                tp += 1
            elif pred_same and not gt_same:
                fp += 1
            elif not pred_same and gt_same:
                fn += 1

    precision = tp / (tp + fp) if (tp + fp) > 0 else 0.0
    recall = tp / (tp + fn) if (tp + fn) > 0 else 0.0
    f1 = (
        2.0 * precision * recall / (precision + recall)
        if (precision + recall) > 0.0
        else 0.0
    )

    clusters_to_identities: Dict[int, set[str]] = {}
    identity_to_labels: Dict[str, set[int]] = {}
    identity_counts: Dict[str, int] = {}

    noise_count = 0
    for pred, gt in zip(predicted_labels, gt_identities):
        identity_counts[gt] = identity_counts.get(gt, 0) + 1
        identity_to_labels.setdefault(gt, set()).add(pred)
        if pred == -1:
            noise_count += 1
        else:
            clusters_to_identities.setdefault(pred, set()).add(gt)

    incorrect_merges = sum(
        1 for ids in clusters_to_identities.values() if len(ids) > 1
    )
    # Count multi-image identities that were split across >1 cluster or into noise (-1)
    incorrect_splits = 0
    for gt, labels in identity_to_labels.items():
        if identity_counts[gt] > 1 and (len(labels) > 1 or -1 in labels):
            incorrect_splits += 1

    noise_pct = (noise_count / n) * 100.0
    return {
        "total_faces": n,
        "cluster_count": len(clusters_to_identities),
        "noise_count": noise_count,
        "noise_percentage": round(noise_pct, 2),
        "pairwise_tp": tp,
        "pairwise_fp": fp,
        "pairwise_fn": fn,
        "clustering_precision": round(precision, 6),
        "clustering_recall": round(recall, 6),
        "clustering_f1": round(f1, 6),
        "incorrect_merges": incorrect_merges,
        "incorrect_splits": incorrect_splits,
    }
