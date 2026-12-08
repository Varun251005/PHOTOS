"""Face alignment and ArcFace recognition modules."""

from src.recognition.arcface_recognizer import ArcFaceRecognizer
from src.recognition.embedding_utils import (
    ARCFACE_EMBEDDING_DIM,
    cosine_similarity,
    l2_normalize,
    preprocess_aligned_faces,
    validate_embedding,
)
from src.recognition.face_alignment import (
    ARCFACE_INPUT_SIZE,
    ARCFACE_REFERENCE_LANDMARKS,
    AlignedFace,
    align_face,
    align_faces,
    estimate_similarity_transform,
    transform_landmarks,
    validate_landmarks,
)

__all__ = [
    "ARCFACE_EMBEDDING_DIM",
    "ARCFACE_INPUT_SIZE",
    "ARCFACE_REFERENCE_LANDMARKS",
    "AlignedFace",
    "ArcFaceRecognizer",
    "align_face",
    "align_faces",
    "cosine_similarity",
    "estimate_similarity_transform",
    "l2_normalize",
    "preprocess_aligned_faces",
    "transform_landmarks",
    "validate_embedding",
    "validate_landmarks",
]
