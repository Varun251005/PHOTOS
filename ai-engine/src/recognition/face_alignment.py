"""Five-point facial alignment for ArcFace (`112x112`) inference.

Channel ordering convention:
- OpenCV (`cv2.imread` / `cv2.warpAffine` / `cv2.imwrite`) operates in **BGR**
  channel order. `align_face` and `align_faces` preserve the input image's
  channel order (`BGR -> BGR` by default, or `RGB -> RGB` if `convert_bgr_to_rgb=False`
  is passed an RGB array).
- When feeding `arcface_w600k_r50.onnx` in Milestone 4, BGR crops will be
  converted to RGB (`swapRB=True`) and normalized to `(pixel - 127.5) / 127.5`
  or `128.0` per the ArcFace ONNX contract.
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import List, Sequence

import cv2
import numpy as np

from src.detection.postprocessing import FaceDetection

ARCFACE_INPUT_SIZE: int = 112

# Canonical 112x112 ArcFace 5-point reference landmarks:
# [left_eye, right_eye, nose_tip, left_mouth_corner, right_mouth_corner]
ARCFACE_REFERENCE_LANDMARKS: np.ndarray = np.array(
    [
        [38.2946, 51.6963],
        [73.5318, 51.5014],
        [56.0252, 71.7366],
        [41.5493, 92.3655],
        [70.7299, 92.2041],
    ],
    dtype=np.float32,
)


@dataclass(frozen=True, slots=True)
class AlignedFace:
    """Result of aligning a detected face to the canonical 112x112 template."""

    face_index: int
    image: np.ndarray  # (112, 112, 3) uint8 in same channel order as input (or RGB if converted)
    color_order: str  # "BGR" or "RGB"
    transform_matrix: np.ndarray  # (2, 3) float32 affine similarity matrix
    transformed_landmarks: np.ndarray  # (5, 2) float32 landmarks in aligned space
    detection: FaceDetection | None = None


def validate_landmarks(landmarks: np.ndarray | Sequence[Sequence[float]] | None) -> np.ndarray:
    """Validate 5-point facial landmarks and return a `(5, 2)` float32 array.

    Raises:
        ValueError: If landmarks are missing, wrong shape, non-finite, or degenerate.
    """
    if landmarks is None:
        raise ValueError("Landmarks cannot be None.")

    pts = np.asarray(landmarks, dtype=np.float32)
    if pts.shape != (5, 2):
        raise ValueError(f"Expected landmarks with shape (5, 2), got {pts.shape}.")

    if not np.all(np.isfinite(pts)):
        raise ValueError("Landmarks contain NaN or infinite coordinates.")

    # Reject collapsed or nearly-collinear landmark configurations.
    centered = pts - pts.mean(axis=0, keepdims=True)
    cov = centered.T @ centered
    eigvals = np.linalg.eigvalsh(cov)
    if float(eigvals.max()) < 1e-3 or float(eigvals.min()) < 1e-5:
        raise ValueError("Landmarks are collapsed or collinear; cannot align.")

    return pts


def estimate_similarity_transform(
    src_landmarks: np.ndarray,
    dst_landmarks: np.ndarray = ARCFACE_REFERENCE_LANDMARKS,
) -> np.ndarray:
    """Estimate a 2D similarity transform (scale, rotation, translation) via Umeyama SVD.

    Args:
        src_landmarks: `(5, 2)` source facial landmarks in pixel coordinates.
        dst_landmarks: `(5, 2)` canonical target landmarks (default 112x112 ArcFace).

    Returns:
        `(2, 3)` `float32` affine matrix suitable for `cv2.warpAffine`.
    """
    src = validate_landmarks(src_landmarks).astype(np.float64)
    dst = validate_landmarks(dst_landmarks).astype(np.float64)

    num = src.shape[0]
    src_mean = src.mean(axis=0)
    dst_mean = dst.mean(axis=0)

    src_demean = src - src_mean
    dst_demean = dst - dst_mean

    # Covariance matrix (2x2)
    A = (dst_demean.T @ src_demean) / float(num)

    d = np.ones((2,), dtype=np.float64)
    if np.linalg.det(A) < 0:
        d[1] = -1.0

    U, S, Vt = np.linalg.svd(A)
    rank = np.linalg.matrix_rank(A)
    if rank == 0:
        raise ValueError("Degenerate landmark covariance; similarity transform undefined.")

    T = np.eye(3, dtype=np.float64)
    if rank == 1:
        if np.linalg.det(U) * np.linalg.det(Vt) > 0:
            T[:2, :2] = U @ Vt
        else:
            s_save = d[1]
            d[1] = -1.0
            T[:2, :2] = U @ np.diag(d) @ Vt
            d[1] = s_save
    else:
        T[:2, :2] = U @ np.diag(d) @ Vt

    src_var = float(np.sum(src_demean ** 2) / float(num))
    if src_var < 1e-8:
        raise ValueError("Source landmark variance is too small.")

    scale = float(np.sum(S * d)) / src_var
    if not np.isfinite(scale) or scale <= 0.0:
        raise ValueError(f"Invalid estimated similarity scale: {scale}")

    T[:2, :2] *= scale
    T[:2, 2] = dst_mean - (T[:2, :2] @ src_mean)

    return T[:2, :].astype(np.float32)


def transform_landmarks(landmarks: np.ndarray, matrix: np.ndarray) -> np.ndarray:
    """Apply a `(2, 3)` affine matrix to `(N, 2)` landmark coordinates."""
    pts = np.asarray(landmarks, dtype=np.float32)
    M = np.asarray(matrix, dtype=np.float32)
    if M.shape != (2, 3):
        raise ValueError(f"Expected transform matrix shape (2, 3), got {M.shape}.")
    ones = np.ones((pts.shape[0], 1), dtype=np.float32)
    hom = np.hstack([pts, ones])  # (N, 3)
    return (hom @ M.T).astype(np.float32)


def align_face(
    image: np.ndarray,
    landmarks: np.ndarray | Sequence[Sequence[float]],
    output_size: int = ARCFACE_INPUT_SIZE,
    color_order: str = "BGR",
    convert_to_rgb: bool = False,
    face_index: int = 0,
    detection: FaceDetection | None = None,
) -> AlignedFace:
    """Warp a single face into a canonical `112x112` aligned crop.

    Args:
        image: Input image `(H, W, 3)` uint8.
        landmarks: `(5, 2)` facial landmarks `[left_eye, right_eye, nose, l_mouth, r_mouth]`.
        output_size: Square output dimension (112 for ArcFace).
        color_order: Channel ordering of `image` (`"BGR"` or `"RGB"`).
        convert_to_rgb: If True and `color_order == "BGR"`, convert output crop to RGB.
        face_index: Index of this face within the source image.
        detection: Optional originating `FaceDetection`.
    """
    if image is None or image.ndim != 3 or image.shape[2] != 3:
        raise ValueError("Expected a 3-channel image with shape (H, W, 3).")
    if output_size <= 0:
        raise ValueError(f"Invalid output_size: {output_size}")

    order = color_order.upper()
    if order not in ("BGR", "RGB"):
        raise ValueError(f"Unsupported color_order: {color_order!r}")

    pts = validate_landmarks(landmarks)
    scale_factor = float(output_size) / float(ARCFACE_INPUT_SIZE)
    dst = ARCFACE_REFERENCE_LANDMARKS * scale_factor

    M = estimate_similarity_transform(pts, dst)
    warped = cv2.warpAffine(
        image,
        M,
        (output_size, output_size),
        flags=cv2.INTER_LINEAR,
        borderMode=cv2.BORDER_CONSTANT,
        borderValue=(0, 0, 0),
    )

    out_order = order
    if convert_to_rgb and order == "BGR":
        warped = cv2.cvtColor(warped, cv2.COLOR_BGR2RGB)
        out_order = "RGB"

    warped_landmarks = transform_landmarks(pts, M)
    return AlignedFace(
        face_index=face_index,
        image=warped,
        color_order=out_order,
        transform_matrix=M,
        transformed_landmarks=warped_landmarks,
        detection=detection,
    )


def align_faces(
    image: np.ndarray,
    detections: Sequence[FaceDetection],
    output_size: int = ARCFACE_INPUT_SIZE,
    color_order: str = "BGR",
    convert_to_rgb: bool = False,
) -> List[AlignedFace]:
    """Align all valid detected faces in an image, skipping invalid landmarks safely."""
    aligned: List[AlignedFace] = []
    for idx, det in enumerate(detections):
        try:
            aligned.append(
                align_face(
                    image=image,
                    landmarks=det.landmarks,
                    output_size=output_size,
                    color_order=color_order,
                    convert_to_rgb=convert_to_rgb,
                    face_index=idx,
                    detection=det,
                )
            )
        except ValueError:
            # Invalid or degenerate landmarks are skipped safely without crashing.
            continue
    return aligned
