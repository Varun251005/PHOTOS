"""Unit and integration tests for 5-point ArcFace face alignment."""

from __future__ import annotations

from pathlib import Path
import sys
import unittest

import cv2
import numpy as np

AI_ENGINE_ROOT = Path(__file__).resolve().parents[1]
if str(AI_ENGINE_ROOT) not in sys.path:
    sys.path.insert(0, str(AI_ENGINE_ROOT))

from src.detection.postprocessing import FaceDetection  # noqa: E402
from src.detection.scrfd_detector import ScrfdDetector  # noqa: E402
from src.recognition.face_alignment import (  # noqa: E402
    ARCFACE_INPUT_SIZE,
    ARCFACE_REFERENCE_LANDMARKS,
    align_face,
    align_faces,
    estimate_similarity_transform,
    transform_landmarks,
    validate_landmarks,
)

MODEL_PATH = AI_ENGINE_ROOT / "models" / "buffalo_l" / "scrfd_10g.onnx"
DATASET_DIR = AI_ENGINE_ROOT / "datasets" / "face_detection"


class FaceAlignmentUnitTests(unittest.TestCase):
    def test_similarity_transform_recovers_canonical_landmarks(self) -> None:
        # Construct a synthetic similarity-transformed face (scale=2.2, rot=18deg, shift=(80, 50))
        theta = np.deg2rad(18.0)
        scale = 2.2
        R = np.array(
            [[np.cos(theta), -np.sin(theta)], [np.sin(theta), np.cos(theta)]],
            dtype=np.float32,
        )
        src_pts = (ARCFACE_REFERENCE_LANDMARKS @ (scale * R.T)) + np.array(
            [80.0, 50.0], dtype=np.float32
        )

        M = estimate_similarity_transform(src_pts, ARCFACE_REFERENCE_LANDMARKS)
        self.assertEqual(M.shape, (2, 3))

        recovered = transform_landmarks(src_pts, M)
        max_err = float(np.max(np.abs(recovered - ARCFACE_REFERENCE_LANDMARKS)))
        self.assertLess(max_err, 1e-3)

    def test_invalid_landmarks_rejected_safely(self) -> None:
        dummy_img = np.zeros((200, 200, 3), dtype=np.uint8)
        invalid_cases = [
            None,
            np.zeros((4, 2), dtype=np.float32),
            np.full((5, 2), np.nan, dtype=np.float32),
            np.zeros((5, 2), dtype=np.float32),  # collapsed
            np.array(
                [[10, 10], [20, 20], [30, 30], [40, 40], [50, 50]],
                dtype=np.float32,
            ),  # collinear
        ]
        for bad in invalid_cases:
            with self.assertRaises(ValueError):
                validate_landmarks(bad)
            if bad is not None:
                with self.assertRaises(ValueError):
                    align_face(dummy_img, bad)

        # align_faces skips invalid entries without crashing
        valid_det = FaceDetection(
            bbox=np.array([10, 10, 120, 120], dtype=np.float32),
            score=0.95,
            landmarks=ARCFACE_REFERENCE_LANDMARKS.copy(),
        )
        bad_det = FaceDetection(
            bbox=np.array([0, 0, 50, 50], dtype=np.float32),
            score=0.9,
            landmarks=np.zeros((5, 2), dtype=np.float32),
        )
        results = align_faces(dummy_img, [bad_det, valid_det])
        self.assertEqual(len(results), 1)
        self.assertEqual(results[0].face_index, 1)

    def test_color_order_preserved_and_optional_rgb_conversion(self) -> None:
        img_bgr = np.zeros((200, 200, 3), dtype=np.uint8)
        img_bgr[:, :, 0] = 255  # Pure Blue in BGR
        pts = ARCFACE_REFERENCE_LANDMARKS + np.array([40.0, 40.0], dtype=np.float32)

        bgr_crop = align_face(img_bgr, pts, color_order="BGR", convert_to_rgb=False)
        self.assertEqual(bgr_crop.color_order, "BGR")
        self.assertEqual(bgr_crop.image.shape, (112, 112, 3))
        self.assertEqual(tuple(bgr_crop.image[56, 56]), (255, 0, 0))

        rgb_crop = align_face(img_bgr, pts, color_order="BGR", convert_to_rgb=True)
        self.assertEqual(rgb_crop.color_order, "RGB")
        self.assertEqual(tuple(rgb_crop.image[56, 56]), (0, 0, 255))


class FaceAlignmentIntegrationTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.detector = ScrfdDetector(model_path=MODEL_PATH, conf_threshold=0.5)

    def test_single_face_alignments_match_112x112_and_reference_geometry(self) -> None:
        for name in ("maya_single.png", "leo_single.png", "sofia_single.png"):
            img = cv2.imread(str(DATASET_DIR / name))
            self.assertIsNotNone(img)
            dets = self.detector.detect(img)
            self.assertEqual(len(dets), 1)
            aligned = align_faces(img, dets)
            self.assertEqual(len(aligned), 1)
            crop = aligned[0]
            self.assertEqual(crop.image.shape, (ARCFACE_INPUT_SIZE, ARCFACE_INPUT_SIZE, 3))
            self.assertEqual(crop.image.dtype, np.uint8)
            mean_err = float(
                np.mean(
                    np.linalg.norm(
                        crop.transformed_landmarks - ARCFACE_REFERENCE_LANDMARKS,
                        axis=1,
                    )
                )
            )
            # Real smiling portraits under 4-DOF similarity have ~2-6 px natural
            # expression residual relative to the neutral ArcFace template.
            self.assertLess(mean_err, 8.0)

    def test_multi_face_group_produces_independent_112x112_crops(self) -> None:
        img = cv2.imread(str(DATASET_DIR / "group_three_faces.png"))
        self.assertIsNotNone(img)
        dets = self.detector.detect(img)
        aligned = align_faces(img, dets)
        self.assertEqual(len(aligned), 3)
        for crop in aligned:
            self.assertEqual(crop.image.shape, (112, 112, 3))
        # Ensure crops are genuinely distinct faces
        self.assertGreater(
            float(np.mean(np.abs(aligned[0].image.astype(np.float32) - aligned[1].image.astype(np.float32)))),
            5.0,
        )


if __name__ == "__main__":
    unittest.main()
