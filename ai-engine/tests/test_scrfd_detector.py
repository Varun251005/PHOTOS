"""Unit and integration tests for Pixora SCRFD face detection."""

from __future__ import annotations

from pathlib import Path
import sys
import unittest

import cv2
import numpy as np

AI_ENGINE_ROOT = Path(__file__).resolve().parents[1]
if str(AI_ENGINE_ROOT) not in sys.path:
    sys.path.insert(0, str(AI_ENGINE_ROOT))

from src.detection.postprocessing import (  # noqa: E402
    distance2bbox,
    distance2kps,
    generate_anchor_centers,
    nms,
)
from src.detection.preprocessing import preprocess_image  # noqa: E402
from src.detection.scrfd_detector import ScrfdDetector  # noqa: E402

MODEL_PATH = AI_ENGINE_ROOT / "models" / "buffalo_l" / "scrfd_10g.onnx"
DATASET_DIR = AI_ENGINE_ROOT / "datasets" / "face_detection"


class ScrfdPreprocessingTests(unittest.TestCase):
    def test_preprocess_aspect_ratio_rgb_and_normalization(self) -> None:
        # Solid BGR color (B=0, G=128, R=255) -> RGB (255, 128, 0)
        img = np.zeros((300, 600, 3), dtype=np.uint8)
        img[:, :, 1] = 128
        img[:, :, 2] = 255

        prep = preprocess_image(img, input_size=(640, 640))
        self.assertEqual(prep.blob.shape, (1, 3, 640, 640))
        self.assertEqual(prep.blob.dtype, np.float32)
        self.assertAlmostEqual(prep.det_scale, 640 / 600, places=4)

        # Verify BGR->RGB swap & (x - 127.5) / 128.0 in active region
        r_val = float(prep.blob[0, 0, 10, 10])
        g_val = float(prep.blob[0, 1, 10, 10])
        b_val = float(prep.blob[0, 2, 10, 10])
        self.assertAlmostEqual(r_val, (255.0 - 127.5) / 128.0, places=3)
        self.assertAlmostEqual(g_val, (128.0 - 127.5) / 128.0, places=3)
        self.assertAlmostEqual(b_val, (0.0 - 127.5) / 128.0, places=3)


class ScrfdPostprocessingTests(unittest.TestCase):
    def test_anchor_counts_match_640x640_model_outputs(self) -> None:
        self.assertEqual(generate_anchor_centers(80, 80, stride=8).shape, (12800, 2))
        self.assertEqual(generate_anchor_centers(40, 40, stride=16).shape, (3200, 2))
        self.assertEqual(generate_anchor_centers(20, 20, stride=32).shape, (800, 2))

    def test_distance_decoders_and_nms(self) -> None:
        pts = np.array([[100.0, 100.0]], dtype=np.float32)
        box_dist = np.array([[10.0, 20.0, 30.0, 40.0]], dtype=np.float32)
        boxes = distance2bbox(pts, box_dist)
        np.testing.assert_allclose(boxes[0], [90.0, 80.0, 130.0, 140.0])

        kps_dist = np.array(
            [[-5.0, -5.0, 5.0, -5.0, 0.0, 0.0, -4.0, 6.0, 4.0, 6.0]],
            dtype=np.float32,
        )
        kps = distance2kps(pts, kps_dist)
        self.assertEqual(kps.shape, (1, 5, 2))
        np.testing.assert_allclose(kps[0, 0], [95.0, 95.0])

        # Overlapping vs distinct boxes
        nms_boxes = np.array(
            [
                [10.0, 10.0, 50.0, 50.0],
                [12.0, 12.0, 52.0, 52.0],
                [200.0, 200.0, 240.0, 240.0],
            ],
            dtype=np.float32,
        )
        nms_scores = np.array([0.9, 0.7, 0.85], dtype=np.float32)
        keep = nms(nms_boxes, nms_scores, iou_threshold=0.4)
        self.assertEqual(keep, [0, 2])


class ScrfdDetectorIntegrationTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.detector = ScrfdDetector(model_path=MODEL_PATH, conf_threshold=0.5)

    def test_blank_image_returns_no_faces(self) -> None:
        blank = np.full((480, 640, 3), 240, dtype=np.uint8)
        faces = self.detector.detect(blank)
        self.assertEqual(faces, [])

    def test_single_face_portraits(self) -> None:
        for filename in ("maya_single.png", "leo_single.png", "sofia_single.png"):
            img = cv2.imread(str(DATASET_DIR / filename))
            self.assertIsNotNone(img, f"Missing dataset image: {filename}")
            faces = self.detector.detect(img)
            self.assertEqual(
                len(faces),
                1,
                f"Expected 1 face in {filename}, got {len(faces)}",
            )
            face = faces[0]
            self.assertGreater(face.score, 0.7)
            self.assertEqual(face.landmarks.shape, (5, 2))
            x1, y1, x2, y2 = face.bbox
            self.assertLess(x1, x2)
            self.assertLess(y1, y2)
            for lx, ly in face.landmarks:
                self.assertGreaterEqual(lx, x1 - 5.0)
                self.assertLessEqual(lx, x2 + 5.0)
                self.assertGreaterEqual(ly, y1 - 5.0)
                self.assertLessEqual(ly, y2 + 5.0)

    def test_multi_face_group_image(self) -> None:
        img = cv2.imread(str(DATASET_DIR / "group_three_faces.png"))
        self.assertIsNotNone(img)
        faces = self.detector.detect(img)
        self.assertEqual(len(faces), 3)
        for face in faces:
            self.assertGreater(face.score, 0.7)

    def test_small_faces_scene(self) -> None:
        img = cv2.imread(str(DATASET_DIR / "small_faces_scene.png"))
        self.assertIsNotNone(img)
        faces = self.detector.detect(img)
        self.assertGreaterEqual(len(faces), 2)


if __name__ == "__main__":
    unittest.main()
