"""Unit and integration tests for pairwise ArcFace cosine similarity matching."""

from __future__ import annotations

from pathlib import Path
import sys
import unittest

import numpy as np

AI_ENGINE_ROOT = Path(__file__).resolve().parents[1]
if str(AI_ENGINE_ROOT) not in sys.path:
    sys.path.insert(0, str(AI_ENGINE_ROOT))

from src.recognition.face_matching import (  # noqa: E402
    ThresholdConfig,
    build_similarity_report,
    compare_pair,
    cosine_similarity_score,
    pairwise_similarity_matrix,
    validate_embedding_for_matching,
)

EMBEDDINGS_DIR = AI_ENGINE_ROOT / "outputs" / "embeddings"


class FaceMatchingUnitTests(unittest.TestCase):
    def test_validation_rejects_invalid_dim_nan_zero_and_unnormalized(self) -> None:
        with self.assertRaises(ValueError):
            validate_embedding_for_matching(np.ones((256,), dtype=np.float32))
        with self.assertRaises(ValueError):
            validate_embedding_for_matching(np.zeros((512,), dtype=np.float32))
        with self.assertRaises(ValueError):
            validate_embedding_for_matching(np.full((512,), np.nan, dtype=np.float32))
        # Unnormalized vector rejected when require_normalized=True
        unnorm = np.ones((512,), dtype=np.float32) * 2.0
        with self.assertRaises(ValueError):
            validate_embedding_for_matching(unnorm, require_normalized=True)

    def test_cosine_similarity_bounds_and_symmetry(self) -> None:
        v1 = np.zeros((512,), dtype=np.float32)
        v1[0] = 1.0
        v2 = np.zeros((512,), dtype=np.float32)
        v2[1] = 1.0
        v3 = -v1

        self.assertAlmostEqual(cosine_similarity_score(v1, v1), 1.0, places=6)
        self.assertAlmostEqual(cosine_similarity_score(v1, v2), 0.0, places=6)
        self.assertAlmostEqual(cosine_similarity_score(v1, v3), -1.0, places=6)

        mat_res = pairwise_similarity_matrix([v1, v2, v3], labels=["a", "b", "c"])
        self.assertEqual(mat_res.matrix.shape, (3, 3))
        np.testing.assert_allclose(mat_res.matrix, mat_res.matrix.T, atol=1e-6)
        np.testing.assert_allclose(np.diag(mat_res.matrix), [1.0, 1.0, 1.0], atol=1e-6)

    def test_configurable_threshold_defaults_uncalibrated(self) -> None:
        cfg = ThresholdConfig()
        self.assertIsNone(cfg.threshold)
        self.assertEqual(cfg.calibration_source, "uncalibrated")

        v1 = np.zeros((512,), dtype=np.float32)
        v1[0] = 1.0
        pair = compare_pair("p1", v1, "p2", v1, threshold_config=cfg)
        self.assertIsNone(pair.predicted_match)

        calibrated = ThresholdConfig(threshold=0.6, calibration_source="test")
        pair_cal = compare_pair("p1", v1, "p2", v1, threshold_config=calibrated)
        self.assertTrue(pair_cal.predicted_match)

        with self.assertRaises(ValueError):
            ThresholdConfig(threshold=1.5)


class FaceMatchingIntegrationTests(unittest.TestCase):
    def test_existing_embeddings_pairwise_matrix_and_separation(self) -> None:
        names = [
            "maya_single_face_0",
            "group_three_faces_face_0",
            "sofia_single_face_0",
            "group_three_faces_face_1",
            "leo_single_face_0",
            "group_three_faces_face_2",
        ]
        embeddings = {name: np.load(EMBEDDINGS_DIR / f"{name}.npy") for name in names}
        identities = {
            "maya_single_face_0": "maya",
            "group_three_faces_face_0": "maya",
            "sofia_single_face_0": "sofia",
            "group_three_faces_face_1": "sofia",
            "leo_single_face_0": "leo",
            "group_three_faces_face_2": "leo",
        }

        report = build_similarity_report(embeddings, identity_by_id=identities)
        summary = report["summary"]

        self.assertEqual(summary["embedding_count"], 6)
        self.assertEqual(summary["embedding_dim"], 512)
        self.assertIsNone(summary["threshold"])
        self.assertIn("not a probability", summary["metric_note"])

        mat = np.array(report["matrix"], dtype=np.float32)
        self.assertEqual(mat.shape, (6, 6))
        np.testing.assert_allclose(mat, mat.T, atol=1e-5)
        np.testing.assert_allclose(np.diag(mat), np.ones(6), atol=1e-5)

        # Same-person min must cleanly exceed different-person max
        same_min = summary["same_person_stats"]["min"]
        diff_max = summary["different_person_stats"]["max"]
        self.assertGreater(same_min, 0.90)
        self.assertLess(diff_max, 0.45)
        self.assertGreater(summary["separation_margin"], 0.45)


if __name__ == "__main__":
    unittest.main()
