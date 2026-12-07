"""External identity-folder ingestion and identity-disjoint dev/held-out splitting."""

from __future__ import annotations

from dataclasses import dataclass
import json
from pathlib import Path
import random
from typing import Dict, List, Sequence, Tuple

from src.pipeline.dataset_schema import (
    EvaluationDataset,
    EvaluationFaceAnnotation,
    EvaluationImageEntry,
)

IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp", ".bmp"}


@dataclass(frozen=True, slots=True)
class DatasetSplit:
    """Reproducible identity-disjoint development and held-out evaluation datasets."""

    dev: EvaluationDataset
    held_out: EvaluationDataset
    seed: int
    dev_identities: Tuple[str, ...]
    held_out_identities: Tuple[str, ...]


def build_manifest_from_identity_folders(
    root_dir: str | Path,
    dataset_name: str,
    license_note: str,
    output_manifest_path: str | Path | None = None,
) -> EvaluationDataset:
    """Build an `EvaluationDataset` from a directory of `<identity>/<image>` folders.

    Each subfolder name under `root_dir` is treated as one ground-truth identity.
    Single-image identity folders are automatically tagged `singleton_identity`.
    """
    root = Path(root_dir)
    if not root.is_dir():
        raise FileNotFoundError(f"Identity dataset root not found: {root}")
    if not license_note.strip():
        raise ValueError("A non-empty license_note is required.")

    identity_dirs = sorted(p for p in root.iterdir() if p.is_dir())
    if not identity_dirs:
        raise ValueError(f"No identity subdirectories found under {root}")

    entries: List[EvaluationImageEntry] = []
    for id_dir in identity_dirs:
        identity = id_dir.name
        images = sorted(
            p
            for p in id_dir.iterdir()
            if p.is_file() and p.suffix.lower() in IMAGE_EXTENSIONS
        )
        is_singleton = len(images) == 1
        for img_idx, img_path in enumerate(images):
            rel_path = str(img_path.relative_to(root))
            image_id = f"{identity}_{img_idx:04d}"
            tags = ("singleton_identity",) if is_singleton else ("multi_image_identity",)
            entries.append(
                EvaluationImageEntry(
                    image_id=image_id,
                    image_path=rel_path,
                    condition_tags=tags,
                    faces=(
                        EvaluationFaceAnnotation(
                            face_id=f"{image_id}_f0",
                            identity_label=identity,
                            bbox=None,
                            is_singleton=is_singleton,
                        ),
                    ),
                )
            )

    dataset = EvaluationDataset(
        dataset_name=dataset_name,
        license_note=license_note,
        version="1.0",
        root_dir=root,
        images=tuple(entries),
    )

    if output_manifest_path is not None:
        out = Path(output_manifest_path)
        out.parent.mkdir(parents=True, exist_ok=True)
        payload = {
            "dataset_name": dataset.dataset_name,
            "version": dataset.version,
            "license_note": dataset.license_note,
            "images": [
                {
                    "image_id": img.image_id,
                    "image_path": img.image_path,
                    "condition_tags": list(img.condition_tags),
                    "faces": [
                        {
                            "face_id": f.face_id,
                            "identity_label": f.identity_label,
                            "bbox": list(f.bbox) if f.bbox is not None else None,
                            "is_singleton": f.is_singleton,
                        }
                        for f in img.faces
                    ],
                }
                for img in dataset.images
            ],
        }
        out.write_text(json.dumps(payload, indent=2), encoding="utf-8")

    return dataset


def split_dataset_by_identity(
    dataset: EvaluationDataset,
    dev_ratio: float = 0.5,
    seed: int = 42,
) -> DatasetSplit:
    """Split `dataset` into identity-disjoint `dev` and `held_out` subsets.

    Stratifies multi-image identities and single-image identities separately so
    both splits contain multi-photo identities and singletons with zero overlap.
    Images containing multiple identities (e.g. group photos) are assigned to
    whichever split contains their primary identity, and any cross-split faces
    are filtered cleanly to maintain strict identity isolation.
    """
    if not (0.1 <= dev_ratio <= 0.9):
        raise ValueError(f"dev_ratio must be in [0.1, 0.9], got {dev_ratio}.")

    identity_image_counts: Dict[str, int] = {}
    for img in dataset.images:
        for face in img.faces:
            identity_image_counts[face.identity_label] = (
                identity_image_counts.get(face.identity_label, 0) + 1
            )

    multi_ids = sorted(k for k, c in identity_image_counts.items() if c > 1)
    single_ids = sorted(k for k, c in identity_image_counts.items() if c == 1)

    if len(multi_ids) < 2 and len(single_ids) < 2:
        raise ValueError("Need at least 2 identities to create dev and held-out splits.")

    rng = random.Random(seed)
    rng.shuffle(multi_ids)
    rng.shuffle(single_ids)

    def _partition(items: Sequence[str]) -> Tuple[set[str], set[str]]:
        if not items:
            return set(), set()
        if len(items) == 1:
            return {items[0]}, set()
        cut = max(1, min(len(items) - 1, int(round(len(items) * dev_ratio))))
        return set(items[:cut]), set(items[cut:])

    dev_multi, held_multi = _partition(multi_ids)
    dev_single, held_single = _partition(single_ids)

    dev_id_set = dev_multi | dev_single
    held_id_set = held_multi | held_single

    dev_images: List[EvaluationImageEntry] = []
    held_images: List[EvaluationImageEntry] = []

    for img in dataset.images:
        dev_faces = tuple(f for f in img.faces if f.identity_label in dev_id_set)
        held_faces = tuple(f for f in img.faces if f.identity_label in held_id_set)

        if dev_faces and not held_faces:
            dev_images.append(
                EvaluationImageEntry(
                    image_id=img.image_id,
                    image_path=img.image_path,
                    condition_tags=img.condition_tags,
                    faces=dev_faces,
                )
            )
        elif held_faces and not dev_faces:
            held_images.append(
                EvaluationImageEntry(
                    image_id=img.image_id,
                    image_path=img.image_path,
                    condition_tags=img.condition_tags,
                    faces=held_faces,
                )
            )
        elif dev_faces and held_faces:
            # Group photo spanning splits: keep in the split owning the majority
            # of its faces and restrict GT faces to that split's identities.
            if len(dev_faces) >= len(held_faces):
                dev_images.append(
                    EvaluationImageEntry(
                        image_id=img.image_id,
                        image_path=img.image_path,
                        condition_tags=img.condition_tags,
                        faces=dev_faces,
                    )
                )
            else:
                held_images.append(
                    EvaluationImageEntry(
                        image_id=img.image_id,
                        image_path=img.image_path,
                        condition_tags=img.condition_tags,
                        faces=held_faces,
                    )
                )
        else:
            # Negative non-face image: include in held_out evaluation.
            held_images.append(img)

    return DatasetSplit(
        dev=EvaluationDataset(
            dataset_name=f"{dataset.dataset_name}_dev",
            license_note=dataset.license_note,
            version=dataset.version,
            root_dir=dataset.root_dir,
            images=tuple(dev_images),
        ),
        held_out=EvaluationDataset(
            dataset_name=f"{dataset.dataset_name}_held_out",
            license_note=dataset.license_note,
            version=dataset.version,
            root_dir=dataset.root_dir,
            images=tuple(held_images),
        ),
        seed=seed,
        dev_identities=tuple(sorted(dev_id_set)),
        held_out_identities=tuple(sorted(held_id_set)),
    )
