"""Evaluation schema, splitting, calibration, and metrics pipeline."""

from src.pipeline.calibration import (
    CalibratedOperatingPoint,
    calibrate_on_embeddings,
    evaluate_held_out_embeddings,
)
from src.pipeline.dataset_schema import (
    EvaluationDataset,
    EvaluationFaceAnnotation,
    EvaluationImageEntry,
    load_evaluation_dataset,
)
from src.pipeline.dataset_splitter import (
    DatasetSplit,
    build_manifest_from_identity_folders,
    split_dataset_by_identity,
)
from src.pipeline.evaluation_metrics import (
    compute_clustering_metrics,
    compute_detection_metrics,
    compute_distance_distributions,
    compute_far_frr_curve,
)

__all__ = [
    "CalibratedOperatingPoint",
    "DatasetSplit",
    "EvaluationDataset",
    "EvaluationFaceAnnotation",
    "EvaluationImageEntry",
    "build_manifest_from_identity_folders",
    "calibrate_on_embeddings",
    "compute_clustering_metrics",
    "compute_detection_metrics",
    "compute_distance_distributions",
    "compute_far_frr_curve",
    "evaluate_held_out_embeddings",
    "load_evaluation_dataset",
    "split_dataset_by_identity",
]
