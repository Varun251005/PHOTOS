"""Unit tests for evaluation schema, detection, FAR/FRR, and clustering metrics."""

from __future__ import annotations

import json
from pathlib import Path
import sys
import tempfile
import unittest

import numpy as np

AI_ENGINE_ROOT = Path(__file__).resolve().parents[1]
if str(AI_ENGINE_ROOT) not in sys.path:
    sys.path.insert(0, str(AI_ENGINE_ROOT))

from src.pipeline.dataset_schema import (  # noqa: E402
    EvaluationFaceAnnotation,
    load_evaluation_dataset,
)
from src.pipeline.evaluation_metrics import (  # noqa: E402
    compute_clustering_metrics,
    compute_detection_metrics,
    compute_distance_distributions,
    compute_far_frr_curve,
    compute_iou,
    match_detections_to_ground_truth,
)


class EvaluationMetricsUnitTests(unittest.TestCase):
    def test_iou_and_detection_matching(self) -> None:
        self.assertAlmostEqual(compute_iou([0, 0, 10, 10], [0, 0, 10, 10]), 1.0)
        self.assertAlmostEqual(compute_iou([0, 0, 10, 10], [20, 20, 30, 30]), 0.0)

        gt = [
            EvaluationFaceAnnotation("f0", "maya", bbox=(10.0, 10.0, 50.0, 50.0)),
            EvaluationFaceAnnotation("f1", "leo", bbox=(100.0, 10.0, 140.0, 50.0)),
        ]
        preds = [
            [12.0, 12.0, 48.0, 48.0],  # matches maya
            [200.0, 200.0, 230.0, 230.0],  # false positive
        ]
        res = match_detections_to_ground_truth(preds, gt, iou_threshold=0.3)
        self.assertEqual(res.tp, 1)
        self.assertEqual(res.fp, 1)
        self.assertEqual(res.fn, 1)

        det_metrics = compute_detection_metrics(res.tp, res.fp, res.fn)
        self.assertAlmostEqual(det_metrics["precision"], 0.5)
        self.assertAlmostEqual(det_metrics["recall"], 0.5)
        self.assertAlmostEqual(det_metrics["f1"], 0.5)

    def test_distance_distributions_and_far_frr_curve(self) -> None:
        dist = np.array(
            [
                [0.0, 0.1, 0.7],
                [0.1, 0.0, 0.8],
                [0.7, 0.8, 0.0],
            ],
            dtype=np.float32,
        )
        same, diff, summary = compute_distance_distributions(dist, ["a", "a", "b"])
        self.assertEqual(len(same), 1)
        self.assertEqual(len(diff), 2)
        self.assertAlmostEqual(summary["distance_margin"], 0.6, places=5)

        curve = compute_far_frr_curve(same, diff, thresholds=[0.05, 0.4, 0.75])
        # At 0.05: same=0.1 rejected (FRR=1.0), diff=0.7,0.8 rejected (FAR=0.0)
        self.assertAlmostEqual(curve[0]["frr"], 1.0)
        self.assertAlmostEqual(curve[0]["far"], 0.0)
        # At 0.40: same accepted (FRR=0.0), diff rejected (FAR=0.0)
        self.assertAlmostEqual(curve[1]["frr"], 0.0)
        self.assertAlmostEqual(curve[1]["far"], 0.0)
        # At 0.75: 0.7 falsely accepted (FAR=0.5)
        self.assertAlmostEqual(curve[2]["far"], 0.5)

    def test_clustering_metrics_precision_recall_merges_splits_and_noise(self) -> None:
        # 5 faces: [a, a, b, b, singleton_c]
        # Predicted: a1=0, a2=0, b1=0 (merged!), b2=-1 (noise/split!), c=-1 (noise, singleton)
        metrics = compute_clustering_metrics(
            predicted_labels=[0, 0, 0, -1, -1],
            gt_identities=["a", "a", "b", "b", "c"],
        )
        # Pairwise: (a1,a2)=TP; (a1,b1),(a2,b1)=2 FP; (b1,b2)=1 FN
        self.assertEqual(metrics["pairwise_tp"], 1)
        self.assertEqual(metrics["pairwise_fp"], 2)
        self.assertEqual(metrics["pairwise_fn"], 1)
        self.assertAlmostEqual(metrics["clustering_precision"], 1 / 3, places=5)
        self.assertAlmostEqual(metrics["clustering_recall"], 0.5, places=5)
        self.assertEqual(metrics["incorrect_merges"], 1)  # cluster 0 has a and b
        self.assertEqual(metrics["incorrect_splits"], 1)  # b is split into 0 and -1
        self.assertAlmostEqual(metrics["noise_percentage"], 40.0)

    def test_dataset_manifest_requires_license_note(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            bad_manifest = Path(tmp) / "manifest.json"
            bad_manifest.write_text(
                json.dumps({"dataset_name": "test", "images": []}),
                encoding="utf-8",
            )
            with self.assertRaises(ValueError):
                load_evaluation_dataset(bad_manifest)


if __name__ == "__main__":
    unittest.main()
