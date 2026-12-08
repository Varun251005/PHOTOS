"""Unit and integration tests for ArcFace embedding generation."""

from __future__ import annotations

from pathlib import Path
import sys
import unittest

import cv2
import numpy as np

AI_ENGINE_ROOT = Path(__file__).resolve().parents[1]
if str(AI_ENGINE_ROOT) not in sys.path:
    sys.path.insert(0, str(AI_ENGINE_ROOT))

from src.detection.scrfd_detector import ScrfdDetector  # noqa: E402
from src.recognition.arcface_recognizer import ArcFaceRecognizer  # noqa: E402
from src.recognition.embedding_utils import (  # noqa: E402
    ARCFACE_EMBEDDING_DIM,
    cosine_similarity,
    l2_normalize,
    preprocess_aligned_faces,
    validate_embedding,
)
from src.recognition.face_alignment import align_faces  # noqa: E402

DET_MODEL_PATH = AI_ENGINE_ROOT / "models" / "buffalo_l" / "scrfd_10g.onnx"
REC_MODEL_PATH = AI_ENGINE_ROOT / "models" / "buffalo_l" / "arcface_w600k_r50.onnx"
DATASET_DIR = AI_ENGINE_ROOT / "datasets" / "face_detection"


class ArcFaceUnitTests(unittest.TestCase):
    def test_preprocess_nchw_rgb_and_normalization(self) -> None:
        # Pure BGR (B=0, G=128, R=255) -> RGB (255, 128, 0)
        img = np.zeros((112, 112, 3), dtype=np.uint8)
        img[:, :, 1] = 128
        img[:, :, 2] = 255

        blob = preprocess_aligned_faces([img], color_order="BGR")
        self.assertEqual(blob.shape, (1, 3, 112, 112))
        self.assertEqual(blob.dtype, np.float32)
        self.assertAlmostEqual(float(blob[0, 0, 0, 0]), 1.0, places=3)
        self.assertAlmostEqual(float(blob[0, 1, 0, 0]), (128.0 - 127.5) / 127.5, places=3)
        self.assertAlmostEqual(float(blob[0, 2, 0, 0]), -1.0, places=3)

    def test_l2_normalize_and_validation_reject_invalid_inputs(self) -> None:
        vec = np.array([3.0, 4.0] + [0.0] * (ARCFACE_EMBEDDING_DIM - 2), dtype=np.float32)
        normed = l2_normalize(vec)
        validate_embedding(normed)
        self.assertAlmostEqual(float(np.linalg.norm(normed)), 1.0, places=5)

        with self.assertRaises(ValueError):
            l2_normalize(np.zeros((512,), dtype=np.float32))
        with self.assertRaises(ValueError):
            validate_embedding(np.ones((256,), dtype=np.float32))
        with self.assertRaises(ValueError):
            validate_embedding(np.full((512,), np.nan, dtype=np.float32))
        with self.assertRaises(ValueError):
            preprocess_aligned_faces([])
        with self.assertRaises(ValueError):
            preprocess_aligned_faces([np.zeros((64, 64, 3), dtype=np.uint8)])


class ArcFaceIntegrationTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.detector = ScrfdDetector(model_path=DET_MODEL_PATH, conf_threshold=0.5)
        cls.recognizer = ArcFaceRecognizer(model_path=REC_MODEL_PATH)

    def _align_from_file(self, filename: str):
        img = cv2.imread(str(DATASET_DIR / filename))
        self.assertIsNotNone(img, f"Missing dataset image: {filename}")
        dets = self.detector.detect(img)
        aligned = align_faces(img, dets, color_order="BGR")
        self.assertGreater(len(aligned), 0)
        return aligned

    def test_individual_embedding_shape_norm_and_determinism(self) -> None:
        aligned = self._align_from_file("maya_single.png")
        crop = aligned[0].image

        emb1 = self.recognizer.extract(crop)
        emb2 = self.recognizer.extract(crop)

        self.assertEqual(emb1.shape, (512,))
        self.assertTrue(np.all(np.isfinite(emb1)))
        self.assertAlmostEqual(float(np.linalg.norm(emb1)), 1.0, places=5)
        np.testing.assert_allclose(emb1, emb2, atol=1e-6)

    def test_batch_inference_matches_individual_and_separates_identities(self) -> None:
        maya_crop = self._align_from_file("maya_single.png")[0].image
        leo_crop = self._align_from_file("leo_single.png")[0].image
        sofia_crop = self._align_from_file("sofia_single.png")[0].image

        group_aligned = self._align_from_file("group_three_faces.png")
        self.assertEqual(len(group_aligned), 3)

        group_crops = [item.image for item in group_aligned]
        batch_embs = self.recognizer.extract_batch(group_crops)
        self.assertEqual(batch_embs.shape, (3, 512))
        for idx in range(3):
            validate_embedding(batch_embs[idx])
            single_emb = self.recognizer.extract(group_crops[idx])
            np.testing.assert_allclose(batch_embs[idx], single_emb, atol=1e-5)

        maya_emb = self.recognizer.extract(maya_crop)
        leo_emb = self.recognizer.extract(leo_crop)
        sofia_emb = self.recognizer.extract(sofia_crop)

        # Same-person best match in group_three_faces should exceed 0.65
        maya_best = max(cosine_similarity(maya_emb, g) for g in batch_embs)
        leo_best = max(cosine_similarity(leo_emb, g) for g in batch_embs)
        sofia_best = max(cosine_similarity(sofia_emb, g) for g in batch_embs)
        self.assertGreater(maya_best, 0.65)
        self.assertGreater(leo_best, 0.65)
        self.assertGreater(sofia_best, 0.65)

        # Different-person similarity should stay well below same-person match
        self.assertLess(cosine_similarity(maya_emb, leo_emb), 0.45)
        self.assertLess(cosine_similarity(maya_emb, sofia_emb), 0.45)
        self.assertLess(cosine_similarity(leo_emb, sofia_emb), 0.45)

    def test_invalid_aligned_image_rejected_safely(self) -> None:
        with self.assertRaises(ValueError):
            self.recognizer.extract(np.zeros((100, 100, 3), dtype=np.uint8))


if __name__ == "__main__":
    unittest.main()
