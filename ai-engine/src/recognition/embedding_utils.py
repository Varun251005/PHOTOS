"""ArcFace preprocessing, L2 normalization, validation, and similarity helpers."""

from __future__ import annotations

from typing import Sequence

import cv2
import numpy as np

ARCFACE_EMBEDDING_DIM: int = 512
ARCFACE_INPUT_SIZE: tuple[int, int] = (112, 112)
ARCFACE_INPUT_MEAN: float = 127.5
ARCFACE_INPUT_STD: float = 127.5


def preprocess_aligned_faces(
    aligned_images: Sequence[np.ndarray],
    color_order: str = "BGR",
    mean: float = ARCFACE_INPUT_MEAN,
    std: float = ARCFACE_INPUT_STD,
) -> np.ndarray:
    """Convert one or more `(112, 112, 3)` uint8 crops into an NCHW `float32` tensor.

    Args:
        aligned_images: Sequence of aligned face crops with shape `(112, 112, 3)`.
        color_order: Channel order of input crops (`"BGR"` or `"RGB"`).
        mean: Normalization mean (`127.5` for `arcface_w600k_r50.onnx`).
        std: Normalization divisor (`127.5` for `arcface_w600k_r50.onnx`).

    Returns:
        Contiguous `float32` array of shape `(N, 3, 112, 112)` in RGB order.
    """
    if not aligned_images:
        raise ValueError("Expected at least one aligned face image.")

    order = color_order.upper()
    if order not in ("BGR", "RGB"):
        raise ValueError(f"Unsupported color_order: {color_order!r}")

    validated: list[np.ndarray] = []
    for idx, img in enumerate(aligned_images):
        if img is None or not isinstance(img, np.ndarray):
            raise ValueError(f"Aligned image at index {idx} is None or not an ndarray.")
        if img.shape != (112, 112, 3):
            raise ValueError(
                f"Expected aligned image shape (112, 112, 3) at index {idx}, got {img.shape}."
            )
        if not np.all(np.isfinite(img)):
            raise ValueError(f"Aligned image at index {idx} contains non-finite values.")
        validated.append(np.ascontiguousarray(img, dtype=np.uint8))

    swap_rb = order == "BGR"
    blob = cv2.dnn.blobFromImages(
        validated,
        scalefactor=1.0 / std,
        size=ARCFACE_INPUT_SIZE,
        mean=(mean, mean, mean),
        swapRB=swap_rb,
    )
    return np.ascontiguousarray(blob, dtype=np.float32)


def l2_normalize(embeddings: np.ndarray, eps: float = 1e-12) -> np.ndarray:
    """L2-normalize a 1D `(D,)` or 2D `(N, D)` embedding array."""
    arr = np.asarray(embeddings, dtype=np.float32)
    if arr.ndim == 1:
        norm = float(np.linalg.norm(arr))
        if not np.isfinite(norm) or norm < eps:
            raise ValueError("Cannot L2-normalize zero or non-finite embedding vector.")
        return (arr / norm).astype(np.float32)
    if arr.ndim == 2:
        norms = np.linalg.norm(arr, axis=1, keepdims=True)
        if not np.all(np.isfinite(norms)) or np.any(norms < eps):
            raise ValueError("Cannot L2-normalize batch containing zero/non-finite vectors.")
        return (arr / norms).astype(np.float32)
    raise ValueError(f"Expected 1D or 2D embedding array, got shape {arr.shape}.")


def validate_embedding(
    embedding: np.ndarray,
    expected_dim: int = ARCFACE_EMBEDDING_DIM,
    norm_tol: float = 1e-4,
) -> np.ndarray:
    """Verify embedding shape `(512,)`, finite values, and unit L2 norm."""
    vec = np.asarray(embedding, dtype=np.float32)
    if vec.shape != (expected_dim,):
        raise ValueError(
            f"Expected embedding shape ({expected_dim},), got {vec.shape}."
        )
    if not np.all(np.isfinite(vec)):
        raise ValueError("Embedding contains NaN or infinite values.")
    norm = float(np.linalg.norm(vec))
    if abs(norm - 1.0) > norm_tol:
        raise ValueError(f"Expected unit L2 norm (~1.0), got {norm:.6f}.")
    return vec


def cosine_similarity(emb1: np.ndarray, emb2: np.ndarray) -> float:
    """Compute cosine similarity between two 1D embedding vectors."""
    v1 = l2_normalize(np.asarray(emb1, dtype=np.float32).reshape(-1))
    v2 = l2_normalize(np.asarray(emb2, dtype=np.float32).reshape(-1))
    if v1.shape != v2.shape:
        raise ValueError(f"Embedding dimension mismatch: {v1.shape} vs {v2.shape}")
    return float(np.dot(v1, v2))
