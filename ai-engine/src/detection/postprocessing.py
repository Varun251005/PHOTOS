"""SCRFD feature decoding, confidence filtering, NMS, and coordinate mapping."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Dict, List, Sequence, Tuple

import numpy as np


@dataclass(frozen=True, slots=True)
class FaceDetection:
    """Single detected face mapped to original image coordinates."""

    bbox: np.ndarray  # shape (4,) float32 [x1, y1, x2, y2]
    score: float
    landmarks: np.ndarray  # shape (5, 2) float32 [(x, y), ...]


def generate_anchor_centers(
    feat_height: int,
    feat_width: int,
    stride: int,
    num_anchors: int = 2,
) -> np.ndarray:
    """Generate `(N, 2)` anchor center `[x, y]` coordinates for a feature level."""
    grid = np.stack(
        np.mgrid[:feat_height, :feat_width][::-1],
        axis=-1,
    ).astype(np.float32)
    centers = (grid * float(stride)).reshape((-1, 2))
    if num_anchors > 1:
        centers = np.stack([centers] * num_anchors, axis=1).reshape((-1, 2))
    return centers


def distance2bbox(points: np.ndarray, distances: np.ndarray) -> np.ndarray:
    """Decode `(N, 4)` `[left, top, right, bottom]` offsets into `[x1, y1, x2, y2]`."""
    x1 = points[:, 0] - distances[:, 0]
    y1 = points[:, 1] - distances[:, 1]
    x2 = points[:, 0] + distances[:, 2]
    y2 = points[:, 1] + distances[:, 3]
    return np.stack([x1, y1, x2, y2], axis=-1).astype(np.float32)


def distance2kps(points: np.ndarray, distances: np.ndarray) -> np.ndarray:
    """Decode `(N, 10)` landmark offsets into `(N, 5, 2)` `(x, y)` keypoints."""
    preds: List[np.ndarray] = []
    for i in range(0, distances.shape[1], 2):
        px = points[:, 0] + distances[:, i]
        py = points[:, 1] + distances[:, i + 1]
        preds.append(px)
        preds.append(py)
    stacked = np.stack(preds, axis=-1).astype(np.float32)
    return stacked.reshape((stacked.shape[0], -1, 2))


def nms(boxes: np.ndarray, scores: np.ndarray, iou_threshold: float) -> List[int]:
    """Greedy Non-Maximum Suppression returning kept indices ordered by score."""
    if boxes.shape[0] == 0:
        return []

    x1 = boxes[:, 0]
    y1 = boxes[:, 1]
    x2 = boxes[:, 2]
    y2 = boxes[:, 3]
    areas = np.maximum(0.0, x2 - x1 + 1.0) * np.maximum(0.0, y2 - y1 + 1.0)
    order = scores.argsort()[::-1]

    keep: List[int] = []
    while order.size > 0:
        i = int(order[0])
        keep.append(i)
        if order.size == 1:
            break

        rest = order[1:]
        xx1 = np.maximum(x1[i], x1[rest])
        yy1 = np.maximum(y1[i], y1[rest])
        xx2 = np.minimum(x2[i], x2[rest])
        yy2 = np.minimum(y2[i], y2[rest])

        w = np.maximum(0.0, xx2 - xx1 + 1.0)
        h = np.maximum(0.0, yy2 - yy1 + 1.0)
        inter = w * h
        union = areas[i] + areas[rest] - inter
        iou = np.where(union > 0.0, inter / union, 0.0)

        inds = np.where(iou <= iou_threshold)[0]
        order = rest[inds]

    return keep


def decode_scrfd_outputs(
    raw_outputs: Sequence[np.ndarray],
    input_height: int,
    input_width: int,
    det_scale: float,
    orig_height: int,
    orig_width: int,
    strides: Sequence[int] = (8, 16, 32),
    num_anchors: int = 2,
    conf_threshold: float = 0.5,
    nms_threshold: float = 0.4,
    center_cache: Dict[Tuple[int, int, int], np.ndarray] | None = None,
) -> List[FaceDetection]:
    """Decode SCRFD 9-output predictions into original-image `FaceDetection` objects.

    Expected output ordering (matching `scrfd_10g.onnx`):
    - `0..fmc-1`: classification scores per stride `(N_i, 1)`
    - `fmc..2*fmc-1`: bbox distances per stride `(N_i, 4)`
    - `2*fmc..3*fmc-1`: 5-point landmark offsets per stride `(N_i, 10)`
    """
    fmc = len(strides)
    if len(raw_outputs) != fmc * 3:
        raise ValueError(
            f"Expected {fmc * 3} SCRFD output tensors, got {len(raw_outputs)}."
        )

    scores_all: List[np.ndarray] = []
    bboxes_all: List[np.ndarray] = []
    kpss_all: List[np.ndarray] = []

    for idx, stride in enumerate(strides):
        scores = np.asarray(raw_outputs[idx], dtype=np.float32).reshape(-1)
        bbox_preds = np.asarray(raw_outputs[idx + fmc], dtype=np.float32) * float(stride)
        kps_preds = (
            np.asarray(raw_outputs[idx + fmc * 2], dtype=np.float32) * float(stride)
        )

        feat_h = input_height // stride
        feat_w = input_width // stride
        cache_key = (feat_h, feat_w, stride)

        if center_cache is not None and cache_key in center_cache:
            centers = center_cache[cache_key]
        else:
            centers = generate_anchor_centers(
                feat_h,
                feat_w,
                stride=stride,
                num_anchors=num_anchors,
            )
            if center_cache is not None and len(center_cache) < 100:
                center_cache[cache_key] = centers

        if centers.shape[0] != scores.shape[0]:
            raise ValueError(
                f"Anchor count mismatch at stride {stride}: "
                f"expected {centers.shape[0]}, got {scores.shape[0]}."
            )

        pos_inds = np.where(scores >= conf_threshold)[0]
        if pos_inds.size == 0:
            continue

        decoded_boxes = distance2bbox(centers[pos_inds], bbox_preds[pos_inds])
        decoded_kps = distance2kps(centers[pos_inds], kps_preds[pos_inds])

        scores_all.append(scores[pos_inds])
        bboxes_all.append(decoded_boxes)
        kpss_all.append(decoded_kps)

    if not scores_all:
        return []

    scores_cat = np.concatenate(scores_all, axis=0)
    bboxes_cat = np.concatenate(bboxes_all, axis=0) / float(det_scale)
    kpss_cat = np.concatenate(kpss_all, axis=0) / float(det_scale)

    # Clip mapped coordinates cleanly to original image bounds.
    bboxes_cat[:, 0] = np.clip(bboxes_cat[:, 0], 0.0, float(orig_width))
    bboxes_cat[:, 1] = np.clip(bboxes_cat[:, 1], 0.0, float(orig_height))
    bboxes_cat[:, 2] = np.clip(bboxes_cat[:, 2], 0.0, float(orig_width))
    bboxes_cat[:, 3] = np.clip(bboxes_cat[:, 3], 0.0, float(orig_height))

    kpss_cat[:, :, 0] = np.clip(kpss_cat[:, :, 0], 0.0, float(orig_width))
    kpss_cat[:, :, 1] = np.clip(kpss_cat[:, :, 1], 0.0, float(orig_height))

    keep = nms(bboxes_cat, scores_cat, iou_threshold=nms_threshold)
    detections: List[FaceDetection] = []
    for idx in keep:
        detections.append(
            FaceDetection(
                bbox=bboxes_cat[idx].astype(np.float32),
                score=float(scores_cat[idx]),
                landmarks=kpss_cat[idx].astype(np.float32),
            )
        )
    return detections
