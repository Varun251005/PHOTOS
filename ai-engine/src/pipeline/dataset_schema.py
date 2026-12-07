"""Dataset specification and loader for real-world Pixora AI evaluation."""

from __future__ import annotations

from dataclasses import dataclass
import json
from pathlib import Path
from typing import Tuple


@dataclass(frozen=True, slots=True)
class EvaluationFaceAnnotation:
    """Ground-truth annotation for one face inside an evaluation image."""

    face_id: str
    identity_label: str
    bbox: Tuple[float, float, float, float] | None = None  # [x1, y1, x2, y2]
    is_singleton: bool = False


@dataclass(frozen=True, slots=True)
class EvaluationImageEntry:
    """Single image entry with condition tags and ground-truth face labels."""

    image_id: str
    image_path: str
    condition_tags: Tuple[str, ...]
    faces: Tuple[EvaluationFaceAnnotation, ...]


@dataclass(frozen=True, slots=True)
class EvaluationDataset:
    """Validated evaluation dataset manifest."""

    dataset_name: str
    license_note: str
    version: str
    root_dir: Path
    images: Tuple[EvaluationImageEntry, ...]


def load_evaluation_dataset(manifest_path: str | Path) -> EvaluationDataset:
    """Load and validate an evaluation manifest JSON file."""
    path = Path(manifest_path)
    if not path.is_file():
        raise FileNotFoundError(f"Evaluation manifest not found: {path}")

    raw = json.loads(path.read_text(encoding="utf-8"))
    dataset_name = str(raw.get("dataset_name", "")).strip()
    license_note = str(raw.get("license_note", "")).strip()
    version = str(raw.get("version", "1.0")).strip()
    if not dataset_name:
        raise ValueError("Manifest must specify a non-empty 'dataset_name'.")
    if not license_note:
        raise ValueError("Manifest must specify 'license_note' documenting usage terms.")

    raw_images = raw.get("images", [])
    if not raw_images:
        raise ValueError("Manifest contains no image entries.")

    root_dir = path.parent
    seen_face_ids = set()
    entries: list[EvaluationImageEntry] = []

    for item in raw_images:
        image_id = str(item["image_id"])
        image_rel = str(item["image_path"])
        tags = tuple(str(t) for t in item.get("condition_tags", []))
        raw_faces = item.get("faces", [])

        faces: list[EvaluationFaceAnnotation] = []
        for f in raw_faces:
            fid = str(f["face_id"])
            if fid in seen_face_ids:
                raise ValueError(f"Duplicate ground-truth face_id: {fid}")
            seen_face_ids.add(fid)

            bbox_raw = f.get("bbox")
            bbox = (
                (float(bbox_raw[0]), float(bbox_raw[1]), float(bbox_raw[2]), float(bbox_raw[3]))
                if bbox_raw is not None
                else None
            )
            faces.append(
                EvaluationFaceAnnotation(
                    face_id=fid,
                    identity_label=str(f["identity_label"]),
                    bbox=bbox,
                    is_singleton=bool(f.get("is_singleton", False)),
                )
            )

        entries.append(
            EvaluationImageEntry(
                image_id=image_id,
                image_path=image_rel,
                condition_tags=tags,
                faces=tuple(faces),
            )
        )

    return EvaluationDataset(
        dataset_name=dataset_name,
        license_note=license_note,
        version=version,
        root_dir=root_dir,
        images=tuple(entries),
    )
