"""CLI runner for pairwise ArcFace cosine similarity matching and reporting."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys
import time

import numpy as np

AI_ENGINE_ROOT = Path(__file__).resolve().parent
if str(AI_ENGINE_ROOT) not in sys.path:
    sys.path.insert(0, str(AI_ENGINE_ROOT))

from src.recognition.face_matching import (  # noqa: E402
    ThresholdConfig,
    build_similarity_report,
)

# Ground-truth identity mapping for the local evaluation set in outputs/embeddings/
DEFAULT_IDENTITY_MAP = {
    "maya_single_face_0": "maya",
    "group_three_faces_face_0": "maya",
    "sofia_single_face_0": "sofia",
    "group_three_faces_face_1": "sofia",
    "leo_single_face_0": "leo",
    "group_three_faces_face_2": "leo",
}


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Run Pixora pairwise face similarity matching."
    )
    parser.add_argument(
        "--embeddings-dir",
        type=Path,
        default=AI_ENGINE_ROOT / "outputs" / "embeddings",
    )
    parser.add_argument(
        "--output-file",
        type=Path,
        default=AI_ENGINE_ROOT / "outputs" / "embeddings" / "similarity_report.json",
    )
    parser.add_argument(
        "--threshold",
        type=float,
        default=None,
        help="Optional calibrated cosine similarity threshold (default: None / uncalibrated).",
    )
    args = parser.parse_args()

    npy_files = sorted(args.embeddings_dir.glob("*.npy"))
    if not npy_files:
        print(f"No .npy embeddings found in {args.embeddings_dir}")
        return 1

    embeddings_by_id = {p.stem: np.load(p) for p in npy_files}
    threshold_cfg = ThresholdConfig(
        threshold=args.threshold,
        calibration_source="cli_argument" if args.threshold is not None else "uncalibrated",
    )

    t0 = time.perf_counter()
    report = build_similarity_report(
        embeddings_by_id=embeddings_by_id,
        identity_by_id=DEFAULT_IDENTITY_MAP,
        threshold_config=threshold_cfg,
    )
    elapsed_ms = (time.perf_counter() - t0) * 1000.0
    report["summary"]["matching_latency_ms"] = round(elapsed_ms, 3)

    args.output_file.parent.mkdir(parents=True, exist_ok=True)
    args.output_file.write_text(json.dumps(report, indent=2), encoding="utf-8")

    summary = report["summary"]
    print(
        f"Loaded {summary['embedding_count']} embeddings (dim={summary['embedding_dim']}); "
        f"computed matrix in {elapsed_ms:.3f} ms"
    )
    if "same_person_stats" in summary:
        print("Same-person stats:", summary["same_person_stats"])
    if "different_person_stats" in summary:
        print("Different-person stats:", summary["different_person_stats"])
    if "separation_margin" in summary:
        print("Separation margin (min_same - max_diff):", summary["separation_margin"])

    print("\nSame-person comparisons:")
    for item in report["same_person_comparisons"]:
        print(
            f"  {item['left_id']} <-> {item['right_id']}: "
            f"{item['cosine_similarity']:.4f}"
        )

    print("\nDifferent-person comparisons (sample):")
    for item in report["different_person_comparisons"]:
        print(
            f"  {item['left_id']} <-> {item['right_id']}: "
            f"{item['cosine_similarity']:.4f}"
        )

    print(f"\nSaved similarity report to {args.output_file}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
