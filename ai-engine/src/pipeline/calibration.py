"""Development-only threshold calibration and held-out evaluation helpers."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Any, Dict, List, Sequence

import numpy as np

from src.clustering.cluster_utils import FaceRecord, compute_cosine_distance_matrix
from src.clustering.face_clusterer import DbscanConfig, FaceClusterer
from src.pipeline.evaluation_metrics import (
    compute_clustering_metrics,
    compute_distance_distributions,
    compute_far_frr_curve,
)


@dataclass(frozen=True, slots=True)
class CalibratedOperatingPoint:
    """Parameters selected strictly from the development split."""

    distance_threshold: float
    equivalent_similarity_min: float
    dbscan_eps: float
    dbscan_min_samples: int
    dev_far: float
    dev_frr: float
    dev_clustering_f1: float
    calibration_source: str = "dev_split_only"


def calibrate_on_embeddings(
    dev_records: Sequence[FaceRecord],
    dev_identities: Sequence[str],
    eps_grid: Sequence[float] = (0.15, 0.25, 0.30, 0.35, 0.40, 0.45, 0.50, 0.55, 0.65),
    min_samples_grid: Sequence[int] = (2, 3),
    distance_thresholds: Sequence[float] = (
        0.15,
        0.20,
        0.25,
        0.30,
        0.35,
        0.40,
        0.45,
        0.50,
        0.55,
        0.60,
        0.65,
    ),
    max_target_far: float = 0.02,
) -> tuple[CalibratedOperatingPoint, Dict[str, Any]]:
    """Select verification distance threshold and DBSCAN `(eps, min_samples)` on dev only."""
    dist_matrix = compute_cosine_distance_matrix(
        [r.embedding for r in dev_records],
        require_normalized=True,
    )
    same_dists, diff_dists, dist_summary = compute_distance_distributions(
        dist_matrix, dev_identities
    )
    far_frr_curve = compute_far_frr_curve(
        same_dists, diff_dists, thresholds=distance_thresholds
    )

    # Select threshold meeting FAR <= max_target_far with lowest FRR (fallback: min FAR+FRR).
    feasible = [row for row in far_frr_curve if row["far"] <= max_target_far]
    if feasible:
        best_verif = min(feasible, key=lambda r: (r["frr"], r["far"], r["distance_threshold"]))
    else:
        best_verif = min(
            far_frr_curve,
            key=lambda r: (r["far"] + r["frr"], r["far"], r["distance_threshold"]),
        )

    sweep_rows: List[Dict[str, Any]] = []
    for min_s in min_samples_grid:
        for eps in eps_grid:
            cfg = DbscanConfig(
                eps=float(eps),
                min_samples=int(min_s),
                calibration_status="dev_calibration_candidate",
            )
            cluster_res = FaceClusterer(cfg).cluster(dev_records)
            preds = [cluster_res.labels_by_face_id[r.face_id] for r in dev_records]
            metrics = compute_clustering_metrics(preds, dev_identities)
            sweep_rows.append({"eps": float(eps), "min_samples": int(min_s), **metrics})

    # Maximize clustering F1, breaking ties by fewest incorrect merges, then lowest noise%.
    best_cluster = max(
        sweep_rows,
        key=lambda r: (
            r["clustering_f1"],
            -r["incorrect_merges"],
            -r["noise_percentage"],
        ),
    )

    operating_point = CalibratedOperatingPoint(
        distance_threshold=float(best_verif["distance_threshold"]),
        equivalent_similarity_min=float(best_verif["equivalent_similarity_min"]),
        dbscan_eps=float(best_cluster["eps"]),
        dbscan_min_samples=int(best_cluster["min_samples"]),
        dev_far=float(best_verif["far"]),
        dev_frr=float(best_verif["frr"]),
        dev_clustering_f1=float(best_cluster["clustering_f1"]),
    )

    dev_report = {
        "distance_distributions": dist_summary,
        "far_frr_curve": far_frr_curve,
        "dbscan_sweep": sweep_rows,
        "selected_operating_point": {
            "distance_threshold": operating_point.distance_threshold,
            "equivalent_similarity_min": operating_point.equivalent_similarity_min,
            "dbscan_eps": operating_point.dbscan_eps,
            "dbscan_min_samples": operating_point.dbscan_min_samples,
            "dev_far": operating_point.dev_far,
            "dev_frr": operating_point.dev_frr,
            "dev_clustering_f1": operating_point.dev_clustering_f1,
        },
    }
    return operating_point, dev_report


def evaluate_held_out_embeddings(
    held_records: Sequence[FaceRecord],
    held_identities: Sequence[str],
    operating_point: CalibratedOperatingPoint,
    face_conditions: Sequence[Sequence[str]] | None = None,
) -> Dict[str, Any]:
    """Evaluate a dev-calibrated operating point on held-out embeddings."""
    dist_matrix = compute_cosine_distance_matrix(
        [r.embedding for r in held_records],
        require_normalized=True,
    )
    same_dists, diff_dists, dist_summary = compute_distance_distributions(
        dist_matrix, held_identities
    )
    verif_at_op = compute_far_frr_curve(
        same_dists, diff_dists, thresholds=[operating_point.distance_threshold]
    )[0]

    cfg = DbscanConfig(
        eps=operating_point.dbscan_eps,
        min_samples=operating_point.dbscan_min_samples,
        calibration_status="held_out_eval_from_dev_calibration",
    )
    cluster_res = FaceClusterer(cfg).cluster(held_records)
    preds = [cluster_res.labels_by_face_id[r.face_id] for r in held_records]
    clustering_metrics = compute_clustering_metrics(preds, held_identities)

    per_condition: Dict[str, Dict[str, Any]] = {}
    if face_conditions is not None:
        all_tags = sorted({tag for tags in face_conditions for tag in tags})
        for tag in all_tags:
            idxs = [i for i, tags in enumerate(face_conditions) if tag in tags]
            if not idxs:
                continue
            sub_preds = [preds[i] for i in idxs]
            sub_gt = [held_identities[i] for i in idxs]
            # Noise and cluster stats within this condition slice
            noise_cnt = sum(1 for p in sub_preds if p == -1)
            per_condition[tag] = {
                "face_count": len(idxs),
                "noise_count": noise_cnt,
                "noise_percentage": round((noise_cnt / len(idxs)) * 100.0, 2),
                "unique_gt_identities": len(set(sub_gt)),
            }

    return {
        "operating_point": {
            "distance_threshold": operating_point.distance_threshold,
            "dbscan_eps": operating_point.dbscan_eps,
            "dbscan_min_samples": operating_point.dbscan_min_samples,
        },
        "distance_distributions": dist_summary,
        "verification_metrics": verif_at_op,
        "clustering_metrics": clustering_metrics,
        "per_condition_summary": per_condition,
    }
