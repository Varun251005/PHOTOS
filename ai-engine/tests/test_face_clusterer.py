"""Unit and integration tests for unsupervised DBSCAN face clustering."""

from __future__ import annotations

from pathlib import Path
import sys
import unittest

import numpy as np

AI_ENGINE_ROOT = Path(__file__).resolve().parents[1]
if str(AI_ENGINE_ROOT) not in sys.path:
    sys.path.insert(0, str(AI_ENGINE_ROOT))

from src.clustering.cluster_utils import (  # noqa: E402
    FaceRecord,
    compute_cosine_distance_matrix,
    load_face_records,
    validate_face_records,
)
from src.clustering.face_clusterer import (  # noqa: E402
    DbscanConfig,
    FaceClusterer,
)
from src.recognition.embedding_utils import l2_normalize  # noqa: E402

METADATA_PATH = AI_ENGINE_ROOT / "outputs" / "embeddings" / "embeddings_metadata.json"


class FaceClustererUnitTests(unittest.TestCase):
    def test_config_and_input_validation(self) -> None:
        with self.assertRaises(ValueError):
            DbscanConfig(eps=0.0, min_samples=2)
        with self.assertRaises(ValueError):
            DbscanConfig(eps=2.5, min_samples=2)
        with self.assertRaises(ValueError):
            DbscanConfig(eps=0.3, min_samples=0)

        with self.assertRaises(ValueError):
            validate_face_records([])

        bad_zero = FaceRecord(
            face_id="zero",
            embedding=np.zeros((512,), dtype=np.float32),
        )
        with self.assertRaises(ValueError):
            validate_face_records([bad_zero])

        bad_unnorm = FaceRecord(
            face_id="unnorm",
            embedding=np.ones((512,), dtype=np.float32) * 3.0,
        )
        with self.assertRaises(ValueError):
            validate_face_records([bad_unnorm])

        bad_nan = FaceRecord(
            face_id="nan",
            embedding=np.full((512,), np.nan, dtype=np.float32),
        )
        with self.assertRaises(ValueError):
            validate_face_records([bad_nan])

    def test_synthetic_clusters_and_noise_handling(self) -> None:
        rng = np.random.default_rng(42)

        base_a = np.zeros((512,), dtype=np.float32)
        base_a[0] = 1.0
        base_b = np.zeros((512,), dtype=np.float32)
        base_b[1] = 1.0
        outlier = np.zeros((512,), dtype=np.float32)
        outlier[2] = 1.0

        def jitter(vec: np.ndarray) -> np.ndarray:
            noise = rng.normal(0.0, 0.01, size=(512,)).astype(np.float32)
            return l2_normalize(vec + noise)

        records = [
            FaceRecord("a1", jitter(base_a), source_image="img1.png", face_index=0),
            FaceRecord("a2", jitter(base_a), source_image="img2.png", face_index=0),
            FaceRecord("a3", jitter(base_a), source_image="img3.png", face_index=0),
            FaceRecord("b1", jitter(base_b), source_image="img4.png", face_index=0),
            FaceRecord("b2", jitter(base_b), source_image="img5.png", face_index=0),
            FaceRecord("noise_1", outlier, source_image="img6.png", face_index=0),
        ]

        dist = compute_cosine_distance_matrix([r.embedding for r in records])
        self.assertEqual(dist.shape, (6, 6))
        np.testing.assert_allclose(np.diag(dist), np.zeros(6), atol=1e-6)

        res = FaceClusterer(DbscanConfig(eps=0.25, min_samples=2)).cluster(records)
        self.assertEqual(res.cluster_count, 2)
        self.assertEqual(res.noise_count, 1)
        self.assertEqual(res.labels_by_face_id["noise_1"], -1)
        self.assertEqual(res.noise_faces[0].source_image, "img6.png")

        # Cluster A and Cluster B remain separated
        self.assertEqual(
            res.labels_by_face_id["a1"],
            res.labels_by_face_id["a2"],
        )
        self.assertEqual(
            res.labels_by_face_id["a2"],
            res.labels_by_face_id["a3"],
        )
        self.assertEqual(
            res.labels_by_face_id["b1"],
            res.labels_by_face_id["b2"],
        )
        self.assertNotEqual(
            res.labels_by_face_id["a1"],
            res.labels_by_face_id["b1"],
        )


class FaceClustererIntegrationTests(unittest.TestCase):
    def test_real_embeddings_cluster_into_three_people(self) -> None:
        records = load_face_records(METADATA_PATH)
        self.assertEqual(len(records), 6)

        res = FaceClusterer(DbscanConfig(eps=0.30, min_samples=2)).cluster(records)
        self.assertEqual(res.cluster_count, 3)
        self.assertEqual(res.noise_count, 0)

        labels = res.labels_by_face_id
        # Expected controlled pairs share cluster labels
        self.assertEqual(labels["maya_single_face_0"], labels["group_three_faces_face_0"])
        self.assertEqual(labels["sofia_single_face_0"], labels["group_three_faces_face_1"])
        self.assertEqual(labels["leo_single_face_0"], labels["group_three_faces_face_2"])

        # Distinct people are in distinct clusters
        self.assertEqual(
            len(
                {
                    labels["maya_single_face_0"],
                    labels["sofia_single_face_0"],
                    labels["leo_single_face_0"],
                }
            ),
            3,
        )

    def test_parameter_sensitivity_noise_and_overmerge(self) -> None:
        records = load_face_records(METADATA_PATH)

        # Too tight eps (0.005) turns samples into noise (-1)
        tight = FaceClusterer(DbscanConfig(eps=0.005, min_samples=2)).cluster(records)
        self.assertGreater(tight.noise_count, 0)

        # Higher min_samples (3) marks 2-photo people as noise
        high_min = FaceClusterer(DbscanConfig(eps=0.30, min_samples=3)).cluster(records)
        self.assertEqual(high_min.cluster_count, 0)
        self.assertEqual(high_min.noise_count, 6)

        # Over-wide eps (0.70) incorrectly merges different people
        wide = FaceClusterer(DbscanConfig(eps=0.70, min_samples=2)).cluster(records)
        self.assertLess(wide.cluster_count, 3)


if __name__ == "__main__":
    unittest.main()
