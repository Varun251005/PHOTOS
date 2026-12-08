"""ArcFace ONNX Runtime CPU embedding extractor (`arcface_w600k_r50.onnx`)."""

from __future__ import annotations

from pathlib import Path
import time
from typing import List, Sequence, Tuple

import numpy as np
import onnxruntime as ort

from src.recognition.embedding_utils import (
    ARCFACE_EMBEDDING_DIM,
    l2_normalize,
    preprocess_aligned_faces,
    validate_embedding,
)


class ArcFaceRecognizer:
    """CPU ONNX Runtime wrapper for ArcFace 512-D face embedding generation."""

    def __init__(
        self,
        model_path: str | Path,
        providers: Sequence[str] = ("CPUExecutionProvider",),
    ) -> None:
        self.model_path = Path(model_path)
        if not self.model_path.is_file():
            raise FileNotFoundError(f"ArcFace model not found: {self.model_path}")

        session_options = ort.SessionOptions()
        # Suppress non-fatal batch shape warning when running N>1 against
        # metadata declaring [1, 512].
        session_options.log_severity_level = 3

        self.session = ort.InferenceSession(
            str(self.model_path),
            sess_options=session_options,
            providers=list(providers),
        )

        inputs = self.session.get_inputs()
        if len(inputs) != 1:
            raise ValueError(f"Expected 1 ONNX input, found {len(inputs)}.")
        self.input_name: str = inputs[0].name
        self.input_shape = tuple(inputs[0].shape)

        outputs = self.session.get_outputs()
        if len(outputs) != 1:
            raise ValueError(f"Expected 1 ONNX output, found {len(outputs)}.")
        self.output_name: str = outputs[0].name
        self.output_shape = tuple(outputs[0].shape)
        self.embedding_dim: int = ARCFACE_EMBEDDING_DIM

    def extract_batch_with_timing(
        self,
        aligned_images: Sequence[np.ndarray],
        color_order: str = "BGR",
    ) -> Tuple[np.ndarray, float]:
        """Extract `(N, 512)` L2-normalized embeddings and latency in milliseconds."""
        t0 = time.perf_counter()
        blob = preprocess_aligned_faces(aligned_images, color_order=color_order)
        raw_out = self.session.run([self.output_name], {self.input_name: blob})[0]
        raw_arr = np.asarray(raw_out, dtype=np.float32)

        expected_shape = (len(aligned_images), self.embedding_dim)
        if raw_arr.shape != expected_shape:
            raise RuntimeError(
                f"Unexpected ArcFace output shape {raw_arr.shape}, expected {expected_shape}."
            )

        normed = l2_normalize(raw_arr)
        for row in normed:
            validate_embedding(row, expected_dim=self.embedding_dim)

        latency_ms = (time.perf_counter() - t0) * 1000.0
        return normed, latency_ms

    def extract_batch(
        self,
        aligned_images: Sequence[np.ndarray],
        color_order: str = "BGR",
    ) -> np.ndarray:
        """Extract `(N, 512)` L2-normalized embeddings for a batch of 112x112 crops."""
        embeddings, _ = self.extract_batch_with_timing(
            aligned_images, color_order=color_order
        )
        return embeddings

    def extract_with_timing(
        self,
        aligned_image: np.ndarray,
        color_order: str = "BGR",
    ) -> Tuple[np.ndarray, float]:
        """Extract a single `(512,)` L2-normalized embedding and latency in ms."""
        batch, latency_ms = self.extract_batch_with_timing(
            [aligned_image], color_order=color_order
        )
        return batch[0], latency_ms

    def extract(
        self,
        aligned_image: np.ndarray,
        color_order: str = "BGR",
    ) -> np.ndarray:
        """Extract a single `(512,)` L2-normalized embedding."""
        emb, _ = self.extract_with_timing(aligned_image, color_order=color_order)
        return emb
