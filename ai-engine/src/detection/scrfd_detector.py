"""SCRFD ONNX Runtime CPU face detector."""

from __future__ import annotations

from pathlib import Path
import time
from typing import Dict, List, Sequence, Tuple

import cv2
import numpy as np
import onnxruntime as ort

from src.detection.postprocessing import FaceDetection, decode_scrfd_outputs
from src.detection.preprocessing import preprocess_image


class ScrfdDetector:
    """CPU ONNX Runtime wrapper for SCRFD (`scrfd_10g.onnx`)."""

    DEFAULT_STRIDES: Tuple[int, ...] = (8, 16, 32)
    DEFAULT_NUM_ANCHORS: int = 2

    def __init__(
        self,
        model_path: str | Path,
        input_size: Tuple[int, int] = (640, 640),
        conf_threshold: float = 0.5,
        nms_threshold: float = 0.4,
        providers: Sequence[str] = ("CPUExecutionProvider",),
    ) -> None:
        self.model_path = Path(model_path)
        if not self.model_path.is_file():
            raise FileNotFoundError(f"SCRFD model not found: {self.model_path}")

        if input_size[0] % 32 != 0 or input_size[1] % 32 != 0:
            raise ValueError(
                f"SCRFD input_size dimensions must be divisible by 32, got {input_size}"
            )

        self.input_size = (int(input_size[0]), int(input_size[1]))
        self.conf_threshold = float(conf_threshold)
        self.nms_threshold = float(nms_threshold)
        self._center_cache: Dict[Tuple[int, int, int], np.ndarray] = {}

        session_options = ort.SessionOptions()
        self.session = ort.InferenceSession(
            str(self.model_path),
            sess_options=session_options,
            providers=list(providers),
        )

        inputs = self.session.get_inputs()
        if len(inputs) != 1:
            raise ValueError(f"Expected 1 ONNX input, found {len(inputs)}.")
        self.input_name: str = inputs[0].name

        outputs = self.session.get_outputs()
        if len(outputs) != 9:
            raise ValueError(
                f"Expected 9 SCRFD outputs (3 strides x score/bbox/kps), found {len(outputs)}."
            )
        self.output_names: List[str] = [o.name for o in outputs]

    def detect_with_timing(
        self,
        image_bgr: np.ndarray,
        conf_threshold: float | None = None,
        nms_threshold: float | None = None,
        max_num: int = 0,
    ) -> Tuple[List[FaceDetection], float]:
        """Run SCRFD detection on a BGR image and return `(detections, latency_ms)`."""
        conf = self.conf_threshold if conf_threshold is None else float(conf_threshold)
        nms_thr = self.nms_threshold if nms_threshold is None else float(nms_threshold)

        t0 = time.perf_counter()
        prep = preprocess_image(image_bgr, input_size=self.input_size)
        raw_outs = self.session.run(self.output_names, {self.input_name: prep.blob})
        detections = decode_scrfd_outputs(
            raw_outputs=raw_outs,
            input_height=prep.input_height,
            input_width=prep.input_width,
            det_scale=prep.det_scale,
            orig_height=prep.orig_height,
            orig_width=prep.orig_width,
            strides=self.DEFAULT_STRIDES,
            num_anchors=self.DEFAULT_NUM_ANCHORS,
            conf_threshold=conf,
            nms_threshold=nms_thr,
            center_cache=self._center_cache,
        )
        if max_num > 0 and len(detections) > max_num:
            detections = detections[:max_num]
        latency_ms = (time.perf_counter() - t0) * 1000.0
        return detections, latency_ms

    def detect(
        self,
        image_bgr: np.ndarray,
        conf_threshold: float | None = None,
        nms_threshold: float | None = None,
        max_num: int = 0,
    ) -> List[FaceDetection]:
        """Run SCRFD detection on a BGR image and return `FaceDetection` list."""
        detections, _ = self.detect_with_timing(
            image_bgr,
            conf_threshold=conf_threshold,
            nms_threshold=nms_threshold,
            max_num=max_num,
        )
        return detections

    @staticmethod
    def draw_detections(
        image_bgr: np.ndarray,
        detections: Sequence[FaceDetection],
    ) -> np.ndarray:
        """Draw bounding boxes, confidence scores, and 5 facial landmarks."""
        annotated = image_bgr.copy()
        for det in detections:
            x1, y1, x2, y2 = [int(round(v)) for v in det.bbox]
            cv2.rectangle(annotated, (x1, y1), (x2, y2), (0, 210, 255), 2)
            label = f"{det.score:.3f}"
            cv2.putText(
                annotated,
                label,
                (x1, max(14, y1 - 6)),
                cv2.FONT_HERSHEY_SIMPLEX,
                0.5,
                (0, 210, 255),
                1,
                cv2.LINE_AA,
            )
            for idx, (lx, ly) in enumerate(det.landmarks):
                color = (0, 255, 100) if idx < 2 else (60, 120, 255)
                cv2.circle(
                    annotated,
                    (int(round(lx)), int(round(ly))),
                    3,
                    color,
                    -1,
                )
        return annotated
