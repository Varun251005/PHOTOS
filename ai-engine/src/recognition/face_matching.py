"""Pairwise face similarity matching using L2-normalized 512-D ArcFace embeddings.

Important metric note:
    Cosine similarity is a geometric angular similarity score in `[-1.0, 1.0]`
    (inner product of unit-norm embeddings). It is **not** a probability or
    calibrated posterior likelihood.
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Any, Dict, List, Mapping, Sequence

import numpy as np

from src.recognition.embedding_utils import ARCFACE_EMBEDDING_DIM

DEFAULT_NORM_TOLERANCE: float = 1e-4


@dataclass(frozen=True, slots=True)
class ThresholdConfig:
    """Configurable decision threshold for future dataset-driven calibration.

    No production threshold is hardcoded by default (`threshold=None`).
    """

    threshold: float | None = None
    calibration_source: str = "uncalibrated"

    def __post_init__(self) -> None:
        if self.threshold is not None:
            if not np.isfinite(self.threshold) or not (-1.0 <= self.threshold <= 1.0):
                raise ValueError(
                    f"Threshold must be finite and within [-1.0, 1.0], got {self.threshold}."
                )


@dataclass(frozen=True, slots=True)
class PairComparison:
    """Pairwise cosine similarity comparison between two labeled embeddings."""

    left_id: str
    right_id: str
    cosine_similarity: float
    is_same_identity_ground_truth: bool | None = None
    predicted_match: bool | None = None


@dataclass(frozen=True, slots=True)
class SimilarityMatrixResult:
    """Symmetric `(N, N)` pairwise cosine similarity matrix and labels."""

    labels: tuple[str, ...]
    matrix: np.ndarray  # (N, N) float32


def validate_embedding_for_matching(
    embedding: np.ndarray,
    expected_dim: int = ARCFACE_EMBEDDING_DIM,
    require_normalized: bool = True,
    norm_tol: float = DEFAULT_NORM_TOLERANCE,
) -> np.ndarray:
    """Validate shape, finiteness, non-zero norm, and L2 normalization."""
    if embedding is None or not isinstance(embedding, np.ndarray):
        raise ValueError("Embedding must be a numpy.ndarray.")

    vec = np.asarray(embedding, dtype=np.float32)
    if vec.ndim != 1 or vec.shape[0] != expected_dim:
        raise ValueError(
            f"Expected 1D embedding of shape ({expected_dim},), got {vec.shape}."
        )
    if not np.all(np.isfinite(vec)):
        raise ValueError("Embedding contains NaN or infinite values.")

    norm = float(np.linalg.norm(vec))
    if norm < 1e-12:
        raise ValueError("Zero-norm embedding cannot be compared.")

    if require_normalized and abs(norm - 1.0) > norm_tol:
        raise ValueError(
            f"Embedding is not L2-normalized (norm={norm:.6f}, expected 1.0 ± {norm_tol})."
        )

    if not require_normalized:
        vec = (vec / norm).astype(np.float32)
    return vec


def cosine_similarity_score(
    emb_a: np.ndarray,
    emb_b: np.ndarray,
    expected_dim: int = ARCFACE_EMBEDDING_DIM,
    require_normalized: bool = True,
    norm_tol: float = DEFAULT_NORM_TOLERANCE,
) -> float:
    """Compute cosine similarity in `[-1.0, 1.0]` between two embeddings.

    Note:
        This returns a geometric cosine similarity score, not a probability.
    """
    va = validate_embedding_for_matching(
        emb_a,
        expected_dim=expected_dim,
        require_normalized=require_normalized,
        norm_tol=norm_tol,
    )
    vb = validate_embedding_for_matching(
        emb_b,
        expected_dim=expected_dim,
        require_normalized=require_normalized,
        norm_tol=norm_tol,
    )
    score = float(np.dot(va, vb))
    return float(np.clip(score, -1.0, 1.0))


def pairwise_similarity_matrix(
    embeddings: Sequence[np.ndarray],
    labels: Sequence[str] | None = None,
    expected_dim: int = ARCFACE_EMBEDDING_DIM,
    require_normalized: bool = True,
    norm_tol: float = DEFAULT_NORM_TOLERANCE,
) -> SimilarityMatrixResult:
    """Compute an `(N, N)` symmetric cosine similarity matrix."""
    if not embeddings:
        raise ValueError("Expected at least one embedding to build a similarity matrix.")

    if labels is not None and len(labels) != len(embeddings):
        raise ValueError(
            f"Label count ({len(labels)}) must match embedding count ({len(embeddings)})."
        )

    resolved_labels = tuple(
        labels if labels is not None else [f"emb_{i}" for i in range(len(embeddings))]
    )

    validated = np.stack(
        [
            validate_embedding_for_matching(
                emb,
                expected_dim=expected_dim,
                require_normalized=require_normalized,
                norm_tol=norm_tol,
            )
            for emb in embeddings
        ],
        axis=0,
    ).astype(np.float32)

    mat = validated @ validated.T
    mat = np.clip(mat, -1.0, 1.0).astype(np.float32)
    # Enforce exact symmetry and unit diagonal against float32 rounding.
    mat = (0.5 * (mat + mat.T)).astype(np.float32)
    np.fill_diagonal(mat, 1.0)

    return SimilarityMatrixResult(labels=resolved_labels, matrix=mat)


def compare_pair(
    left_id: str,
    left_emb: np.ndarray,
    right_id: str,
    right_emb: np.ndarray,
    is_same_identity: bool | None = None,
    threshold_config: ThresholdConfig | None = None,
) -> PairComparison:
    """Compare two labeled embeddings and optionally evaluate a configured threshold."""
    score = cosine_similarity_score(left_emb, right_emb)
    predicted: bool | None = None
    if threshold_config is not None and threshold_config.threshold is not None:
        predicted = score >= threshold_config.threshold

    return PairComparison(
        left_id=left_id,
        right_id=right_id,
        cosine_similarity=score,
        is_same_identity_ground_truth=is_same_identity,
        predicted_match=predicted,
    )


def build_similarity_report(
    embeddings_by_id: Mapping[str, np.ndarray],
    identity_by_id: Mapping[str, str] | None = None,
    threshold_config: ThresholdConfig | None = None,
) -> Dict[str, Any]:
    """Build a structured pairwise similarity report for a set of embeddings."""
    ids = list(embeddings_by_id.keys())
    vectors = [embeddings_by_id[k] for k in ids]
    matrix_res = pairwise_similarity_matrix(vectors, labels=ids)

    same_person_pairs: List[Dict[str, Any]] = []
    different_person_pairs: List[Dict[str, Any]] = []
    all_pairs: List[Dict[str, Any]] = []

    for i in range(len(ids)):
        for j in range(i + 1, len(ids)):
            left_id = ids[i]
            right_id = ids[j]
            score = float(matrix_res.matrix[i, j])

            same_gt: bool | None = None
            if identity_by_id is not None and left_id in identity_by_id and right_id in identity_by_id:
                same_gt = identity_by_id[left_id] == identity_by_id[right_id]

            predicted: bool | None = None
            if threshold_config is not None and threshold_config.threshold is not None:
                predicted = score >= threshold_config.threshold

            entry: Dict[str, Any] = {
                "left_id": left_id,
                "right_id": right_id,
                "cosine_similarity": round(score, 6),
                "same_identity": same_gt,
                "predicted_match": predicted,
            }
            all_pairs.append(entry)
            if same_gt is True:
                same_person_pairs.append(entry)
            elif same_gt is False:
                different_person_pairs.append(entry)

    same_scores = [p["cosine_similarity"] for p in same_person_pairs]
    diff_scores = [p["cosine_similarity"] for p in different_person_pairs]

    summary: Dict[str, Any] = {
        "metric": "cosine_similarity",
        "metric_note": (
            "Cosine similarity is a geometric vector score in [-1.0, 1.0], "
            "not a probability."
        ),
        "embedding_count": len(ids),
        "embedding_dim": ARCFACE_EMBEDDING_DIM,
        "threshold": threshold_config.threshold if threshold_config else None,
        "calibration_source": (
            threshold_config.calibration_source if threshold_config else "uncalibrated"
        ),
    }

    if same_scores:
        summary["same_person_stats"] = {
            "count": len(same_scores),
            "min": round(min(same_scores), 6),
            "max": round(max(same_scores), 6),
            "mean": round(sum(same_scores) / len(same_scores), 6),
        }
    if diff_scores:
        summary["different_person_stats"] = {
            "count": len(diff_scores),
            "min": round(min(diff_scores), 6),
            "max": round(max(diff_scores), 6),
            "mean": round(sum(diff_scores) / len(diff_scores), 6),
        }
    if same_scores and diff_scores:
        summary["separation_margin"] = round(min(same_scores) - max(diff_scores), 6)

    return {
        "summary": summary,
        "labels": list(matrix_res.labels),
        "matrix": [
            [round(float(v), 6) for v in row] for row in matrix_res.matrix
        ],
        "same_person_comparisons": same_person_pairs,
        "different_person_comparisons": different_person_pairs,
        "all_pair_comparisons": all_pairs,
    }
