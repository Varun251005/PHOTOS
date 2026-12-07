"""Unsupervised DBSCAN face clustering over L2-normalized 512-D embeddings."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Any, Dict, List, Sequence

import numpy as np
from sklearn.cluster import DBSCAN

from src.clustering.cluster_utils import (
    FaceRecord,
    compute_cosine_distance_matrix,
    validate_face_records,
)


@dataclass(frozen=True, slots=True)
class DbscanConfig:
    """Configurable DBSCAN parameters (experimental until dataset-calibrated).

    Cosine distance is `1.0 - cosine_similarity` in `[0.0, 2.0]`.
    """

    eps: float
    min_samples: int = 2
    calibration_status: str = "uncalibrated"

    def __post_init__(self) -> None:
        if not np.isfinite(self.eps) or self.eps <= 0.0 or self.eps > 2.0:
            raise ValueError(f"DBSCAN eps must be in (0.0, 2.0], got {self.eps}.")
        if self.min_samples < 1:
            raise ValueError(
                f"DBSCAN min_samples must be >= 1, got {self.min_samples}."
            )


@dataclass(frozen=True, slots=True)
class FaceCluster:
    """Group of face records assigned to the same DBSCAN cluster (`cluster_id >= 0`)."""

    cluster_id: int
    members: tuple[FaceRecord, ...]


@dataclass(frozen=True, slots=True)
class ClusteringResult:
    """Structured DBSCAN clustering result preserving source photo/face mappings."""

    config: DbscanConfig
    clusters: tuple[FaceCluster, ...]
    noise_faces: tuple[FaceRecord, ...]
    labels_by_face_id: Dict[str, int]
    total_faces: int

    @property
    def cluster_count(self) -> int:
        return len(self.clusters)

    @property
    def noise_count(self) -> int:
        return len(self.noise_faces)

    def to_dict(self) -> Dict[str, Any]:
        return {
            "parameters": {
                "metric": "cosine_distance",
                "eps": self.config.eps,
                "min_samples": self.config.min_samples,
                "calibration_status": self.config.calibration_status,
            },
            "summary": {
                "total_faces": self.total_faces,
                "cluster_count": self.cluster_count,
                "noise_count": self.noise_count,
            },
            "clusters": [
                {
                    "cluster_id": c.cluster_id,
                    "size": len(c.members),
                    "members": [
                        {
                            "face_id": m.face_id,
                            "source_image": m.source_image,
                            "face_index": m.face_index,
                        }
                        for m in c.members
                    ],
                }
                for c in self.clusters
            ],
            "noise": [
                {
                    "face_id": m.face_id,
                    "source_image": m.source_image,
                    "face_index": m.face_index,
                }
                for m in self.noise_faces
            ],
            "labels_by_face_id": dict(self.labels_by_face_id),
        }


class FaceClusterer:
    """Groups normalized face embeddings using scikit-learn DBSCAN on cosine distance."""

    def __init__(self, config: DbscanConfig) -> None:
        self.config = config

    def cluster(self, records: Sequence[FaceRecord]) -> ClusteringResult:
        """Cluster `FaceRecord`s without needing the number of people upfront."""
        vectors = validate_face_records(records, require_normalized=True)
        dist_matrix = compute_cosine_distance_matrix(
            [vectors[i] for i in range(vectors.shape[0])],
            require_normalized=True,
        )

        model = DBSCAN(
            eps=float(self.config.eps),
            min_samples=int(self.config.min_samples),
            metric="precomputed",
        )
        raw_labels = model.fit_predict(dist_matrix)

        grouped: Dict[int, List[FaceRecord]] = {}
        noise: List[FaceRecord] = []
        labels_by_id: Dict[str, int] = {}

        for record, label_raw in zip(records, raw_labels):
            label = int(label_raw)
            labels_by_id[record.face_id] = label
            if label == -1:
                noise.append(record)
            else:
                grouped.setdefault(label, []).append(record)

        clusters = tuple(
            FaceCluster(cluster_id=cid, members=tuple(grouped[cid]))
            for cid in sorted(grouped.keys())
        )

        return ClusteringResult(
            config=self.config,
            clusters=clusters,
            noise_faces=tuple(noise),
            labels_by_face_id=labels_by_id,
            total_faces=len(records),
        )
