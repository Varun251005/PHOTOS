"""Utilities for loading, validating, and computing cosine distances on face records."""

from __future__ import annotations

from dataclasses import dataclass
import json
from pathlib import Path
from typing import List, Sequence

import numpy as np

from src.recognition.embedding_utils import ARCFACE_EMBEDDING_DIM
from src.recognition.face_matching import (
    DEFAULT_NORM_TOLERANCE,
    pairwise_similarity_matrix,
    validate_embedding_for_matching,
)


@dataclass(frozen=True, slots=True)
class FaceRecord:
    """Associates a normalized 512-D embedding with its source photograph and face index."""

    face_id: str
    embedding: np.ndarray
    source_image: str | None = None
    face_index: int | None = None
    embedding_file: str | None = None


def load_face_records(metadata_path: str | Path) -> List[FaceRecord]:
    """Load `FaceRecord` entries from an `embeddings_metadata.json` file."""
    meta_file = Path(metadata_path)
    if not meta_file.is_file():
        raise FileNotFoundError(f"Embedding metadata file not found: {meta_file}")

    payload = json.loads(meta_file.read_text(encoding="utf-8"))
    entries = payload.get("embeddings", [])
    if not entries:
        raise ValueError(f"No embedding entries found in {meta_file}")

    records: List[FaceRecord] = []
    for entry in entries:
        emb_path = Path(entry["embedding_file"])
        if not emb_path.is_file():
            raise FileNotFoundError(f"Missing embedding file: {emb_path}")
        emb = np.load(emb_path)
        records.append(
            FaceRecord(
                face_id=str(entry["id"]),
                embedding=np.asarray(emb, dtype=np.float32),
                source_image=entry.get("source_image"),
                face_index=entry.get("face_index"),
                embedding_file=str(emb_path),
            )
        )
    return records


def validate_face_records(
    records: Sequence[FaceRecord],
    expected_dim: int = ARCFACE_EMBEDDING_DIM,
    require_normalized: bool = True,
    norm_tol: float = DEFAULT_NORM_TOLERANCE,
) -> np.ndarray:
    """Validate all face records and return a stacked `(N, D)` `float32` matrix."""
    if not records:
        raise ValueError("Expected at least one FaceRecord for clustering.")

    seen_ids = set()
    validated_vectors: List[np.ndarray] = []
    for rec in records:
        if not rec.face_id:
            raise ValueError("FaceRecord.face_id cannot be empty.")
        if rec.face_id in seen_ids:
            raise ValueError(f"Duplicate face_id in clustering input: {rec.face_id}")
        seen_ids.add(rec.face_id)

        vec = validate_embedding_for_matching(
            rec.embedding,
            expected_dim=expected_dim,
            require_normalized=require_normalized,
            norm_tol=norm_tol,
        )
        validated_vectors.append(vec)

    return np.stack(validated_vectors, axis=0).astype(np.float32)


def compute_cosine_distance_matrix(
    embeddings: Sequence[np.ndarray],
    expected_dim: int = ARCFACE_EMBEDDING_DIM,
    require_normalized: bool = True,
) -> np.ndarray:
    """Compute symmetric `(N, N)` cosine distance matrix `1.0 - cosine_similarity`."""
    sim_res = pairwise_similarity_matrix(
        embeddings=embeddings,
        expected_dim=expected_dim,
        require_normalized=require_normalized,
    )
    dist = 1.0 - sim_res.matrix
    dist = np.clip(dist, 0.0, 2.0).astype(np.float32)
    dist = (0.5 * (dist + dist.T)).astype(np.float32)
    np.fill_diagonal(dist, 0.0)
    return dist
