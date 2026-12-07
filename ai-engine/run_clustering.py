"""CLI runner for unsupervised DBSCAN face clustering & parameter experiments."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys
from typing import Dict, List

AI_ENGINE_ROOT = Path(__file__).resolve().parent
if str(AI_ENGINE_ROOT) not in sys.path:
    sys.path.insert(0, str(AI_ENGINE_ROOT))

from src.clustering.cluster_utils import load_face_records  # noqa: E402
from src.clustering.face_clusterer import (  # noqa: E402
    ClusteringResult,
    DbscanConfig,
    FaceClusterer,
)

# Ground-truth identity map used strictly by the evaluation script to count
# incorrect merges/splits — never passed to FaceClusterer.
EVAL_IDENTITY_MAP: Dict[str, str] = {
    "maya_single_face_0": "maya",
    "group_three_faces_face_0": "maya",
    "sofia_single_face_0": "sofia",
    "group_three_faces_face_1": "sofia",
    "leo_single_face_0": "leo",
    "group_three_faces_face_2": "leo",
}

EXPERIMENT_GRID = [
    (0.005, 2, "Very tight eps: smaller than natural within-person variation"),
    (0.05, 2, "Tight eps: captures near-identical poses/lighting"),
    (0.15, 2, "Moderate-tight eps: allows slight expression/pose variation"),
    (0.30, 2, "Moderate eps: separates cross-person distance (~0.60+)"),
    (0.50, 2, "Wide eps: approaches closest cross-person distance (~0.604)"),
    (0.70, 2, "Over-wide eps: exceeds cross-person distance, causing merges"),
    (0.30, 3, "Higher min_samples=3: 2-photo identities fall into noise (-1)"),
    (0.30, 1, "min_samples=1: singleton faces form 1-member clusters (no noise)"),
]


def evaluate_clustering(
    result: ClusteringResult,
    identity_map: Dict[str, str],
) -> Dict[str, object]:
    """Count incorrect merges and incorrect splits against evaluation identities."""
    incorrect_merges = 0
    for cluster in result.clusters:
        identities_in_cluster = {
            identity_map[m.face_id]
            for m in cluster.members
            if m.face_id in identity_map
        }
        if len(identities_in_cluster) > 1:
            incorrect_merges += 1

    # An identity is split if its faces land in >1 distinct label or in noise (-1)
    labels_per_identity: Dict[str, List[int]] = {}
    for face_id, identity in identity_map.items():
        if face_id in result.labels_by_face_id:
            labels_per_identity.setdefault(identity, []).append(
                result.labels_by_face_id[face_id]
            )

    incorrect_splits = 0
    for identity, labels in labels_per_identity.items():
        unique_labels = set(labels)
        if len(unique_labels) > 1 or -1 in unique_labels:
            incorrect_splits += 1

    return {
        "incorrect_merges": incorrect_merges,
        "incorrect_splits": incorrect_splits,
    }


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Run Pixora DBSCAN face clustering experiments."
    )
    parser.add_argument(
        "--metadata",
        type=Path,
        default=AI_ENGINE_ROOT / "outputs" / "embeddings" / "embeddings_metadata.json",
    )
    parser.add_argument(
        "--output-file",
        type=Path,
        default=AI_ENGINE_ROOT / "outputs" / "clustering" / "clustering_report.json",
    )
    args = parser.parse_args()

    records = load_face_records(args.metadata)
    experiments = []

    print(f"Loaded {len(records)} normalized 512-D embeddings from {args.metadata}\n")
    print(
        f"{'eps':>6} | {'min_s':>5} | {'clusters':>8} | {'noise':>5} | "
        f"{'merges':>6} | {'splits':>6} | notes"
    )
    print("-" * 88)

    for eps, min_samples, notes in EXPERIMENT_GRID:
        cfg = DbscanConfig(
            eps=eps,
            min_samples=min_samples,
            calibration_status="uncalibrated_experiment",
        )
        res = FaceClusterer(cfg).cluster(records)
        eval_metrics = evaluate_clustering(res, EVAL_IDENTITY_MAP)

        print(
            f"{eps:6.3f} | {min_samples:5d} | {res.cluster_count:8d} | "
            f"{res.noise_count:5d} | {eval_metrics['incorrect_merges']:6d} | "
            f"{eval_metrics['incorrect_splits']:6d} | {notes}"
        )

        entry = res.to_dict()
        entry["evaluation"] = eval_metrics
        entry["notes"] = notes
        experiments.append(entry)

    args.output_file.parent.mkdir(parents=True, exist_ok=True)
    args.output_file.write_text(
        json.dumps(
            {
                "status": "uncalibrated_experiments",
                "total_faces": len(records),
                "experiments": experiments,
            },
            indent=2,
        ),
        encoding="utf-8",
    )
    print(f"\nSaved clustering experiment report to {args.output_file}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
