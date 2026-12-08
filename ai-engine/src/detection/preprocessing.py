"""SCRFD image preprocessing utilities.

Verified against `models/buffalo_l/scrfd_10g.onnx`:
- Input tensor: `input.1` with shape `(1, 3, H, W)`, `float32`.
- Letterbox/top-left canvas resize preserving aspect ratio.
- Channel order: RGB (`swapRB=True` from OpenCV BGR).
- Normalization: `(pixel - 127.5) / 128.0`.
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Tuple

import cv2
import numpy as np

SCRFD_INPUT_MEAN: float = 127.5
SCRFD_INPUT_STD: float = 128.0


@dataclass(frozen=True, slots=True)
class PreprocessedImage:
    """Container for a preprocessed SCRFD input tensor and resize metadata."""

    blob: np.ndarray
    det_scale: float
    orig_height: int
    orig_width: int
    input_height: int
    input_width: int


def preprocess_image(
    image_bgr: np.ndarray,
    input_size: Tuple[int, int] = (640, 640),
    mean: float = SCRFD_INPUT_MEAN,
    std: float = SCRFD_INPUT_STD,
) -> PreprocessedImage:
    """Resize, pad, convert BGR->RGB, and normalize an image for SCRFD.

    Args:
        image_bgr: Input image in OpenCV BGR uint8 format with shape `(H, W, 3)`.
        input_size: Target `(width, height)` network input size.
        mean: Channel mean subtracted before scaling.
        std: Channel divisor after mean subtraction.

    Returns:
        A `PreprocessedImage` holding the NCHW `float32` tensor and scale factor
        needed to map detections back to original pixel coordinates.
    """
    if image_bgr is None or image_bgr.ndim != 3 or image_bgr.shape[2] != 3:
        raise ValueError("Expected a 3-channel BGR image with shape (H, W, 3).")

    target_w, target_h = input_size
    if target_w <= 0 or target_h <= 0:
        raise ValueError(f"Invalid input_size: {input_size}")

    orig_h, orig_w = image_bgr.shape[:2]
    im_ratio = orig_h / orig_w
    model_ratio = target_h / target_w

    if im_ratio > model_ratio:
        new_h = target_h
        new_w = max(1, int(round(new_h / im_ratio)))
    else:
        new_w = target_w
        new_h = max(1, int(round(new_w * im_ratio)))

    det_scale = new_h / orig_h
    resized = cv2.resize(
        image_bgr,
        (new_w, new_h),
        interpolation=cv2.INTER_LINEAR,
    )

    canvas = np.zeros((target_h, target_w, 3), dtype=np.uint8)
    canvas[:new_h, :new_w, :] = resized

    blob = cv2.dnn.blobFromImage(
        canvas,
        scalefactor=1.0 / std,
        size=(target_w, target_h),
        mean=(mean, mean, mean),
        swapRB=True,
    )
    blob = np.ascontiguousarray(blob, dtype=np.float32)

    return PreprocessedImage(
        blob=blob,
        det_scale=float(det_scale),
        orig_height=orig_h,
        orig_width=orig_w,
        input_height=target_h,
        input_width=target_w,
    )
