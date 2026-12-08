"""Tests for 50+ identity external dataset ingestion, splitting, and calibration."""

from __future__ import annotations

from pathlib import Path
import sys
import tempfile
import unittest

import numpy as np

AI_ENGINE_ROOT = Path(__file__).resolve().parents[1]
if str(AI_ENGINE_ROOT) not in sys.path:
    sys.path.insert(0, str(AI_ENGINE_ROOT))

from src.clustering.cluster_utils import FaceRecord  # noqa: E402
from src.pipeline.calibration import (  # noqa: E402
    calibrate_on_embeddings,
    evaluate_held_out_embeddings,
)
from src.pipeline.dataset_splitter import (  # noqa: E402
    build_manifest_from_identity_folders,
    split_dataset_by_identity,
)
from src.recognition.embedding_utils import l2_normalize  # noqa: E402


class ExternalEvaluationTests(unittest.TestCase):
    def test_identity_folder_ingestion_and_disjoint_split_55_identities(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp) / "eval_set"
            # 45 multi-photo identities (3 photos each) + 10 singletons = 55 identities
            for i in range(45):
                pdir = root / f"person_{i:03d}"
                pdir.mkdir(parents=True)
                for j in range(3):
                    (pdir / f"img_{j}.jpg").write_bytes(b"fake_jpg")
            for i in range(45, 55):
                pdir = root / f"person_{i:03d}"
                pdir.mkdir(parents=True)
                (pdir / "img_0.jpg").write_bytes(b"fake_jpg")

            manifest_out = Path(tmp) / "manifest.json"
            dataset = build_manifest_from_identity_folders(
                root_dir=root,
                dataset_name="synthetic_55_ids",
                license_note="Test-only synthetic folder hierarchy",
                output_manifest_path=manifest_out,
            )
            self.assertTrue(manifest_out.is_file())
            self.assertEqual(len(dataset.images), 45 * 3 + 10)

            split1 = split_dataset_by_identity(dataset, dev_ratio=0.5, seed=42)
            split2 = split_dataset_by_identity(dataset, dev_ratio=0.5, seed=42)

            # Deterministic reproducibility
            self.assertEqual(split1.dev_identities, split2.dev_identities)
            self.assertEqual(split1.held_out_identities, split2.held_out_identities)

            # Strict zero identity leakage between dev and held_out
            dev_set = set(split1.dev_identities)
            held_set = set(split1.held_out_identities)
            self.assertEqual(len(dev_set & held_set), 0)
            self.assertEqual(len(dev_set | held_set), 55)

            # Both splits contain multi-image and singleton identities
            dev_singletons = [
                img for img in split1.dev.images if "singleton_identity" in img.condition_tags
            ]
            held_singletons = [
                img for img in split1.held_out.images if "singleton_identity" in img.condition_tags
            ]
            self.assertEqual(len(dev_singletons), 5)
            self.assertEqual(len(held_singletons), 5)

    def test_dev_calibration_and_held_out_evaluation_with_60_identities(self) -> None:
        rng = np.random.default_rng(123)

        def make_split_embeddings(
            num_multi: int,
            num_single: int,
            prefix: str,
        ) -> tuple[list[FaceRecord], list[str], list[tuple[str, ...]]]:
            records: list[FaceRecord] = []
            identities: list[str] = []
            conditions: list[tuple[str, ...]] = []

            for i in range(num_multi):
                proto = l2_normalize(rng.normal(0.0, 1.0, size=(512,)).astype(np.float32))
                identity = f"{prefix}_id_{i:02d}"
                for k, tag in enumerate(
                    ("baseline_portrait", "lighting_low", "pose_angled")
                ):
                    jitter = rng.normal(0.0, 0.015, size=(512,)).astype(np.float32)
                    emb = l2_normalize(proto + jitter)
                    records.append(
                        FaceRecord(
                            face_id=f"{identity}_{k}",
                            embedding=emb,
                            source_image=f"{identity}_{k}.png",
                            face_index=0,
                        )
                    )
                    identities.append(identity)
                    conditions.append((tag,))

            for i in range(num_single):
                proto = l2_normalize(rng.normal(0.0, 1.0, size=(512,)).astype(np.float32))
                identity = f"{prefix}_single_{i:02d}"
                records.append(
                    FaceRecord(
                        face_id=f"{identity}_0",
                        embedding=proto,
                        source_image=f"{identity}_0.png",
                        face_index=0,
                    )
                )
                identities.append(identity)
                conditions.append(("singleton_identity",))

            return records, identities, conditions

        dev_recs, dev_ids, _ = make_split_embeddings(25, 5, "dev")
        held_recs, held_ids, held_conds = make_split_embeddings(25, 5, "held")

        op_point, dev_report = calibrate_on_embeddings(
            dev_recs,
            dev_ids,
            max_target_far=0.01,
        )
        self.assertLessEqual(op_point.dev_far, 0.01)
        self.assertGreater(op_point.dev_clustering_f1, 0.95)
        self.assertIn("dbscan_sweep", dev_report)

        held_report = evaluate_held_out_embeddings(
            held_recs,
            held_ids,
            operating_point=op_point,
            face_conditions=held_conds,
        )
        verif = held_report["verification_metrics"]
        clust = held_report["clustering_metrics"]
        per_cond = held_report["per_condition_summary"]

        self.assertLessEqual(verif["far"], 0.01)
        self.assertLessEqual(verif["frr"], 0.05)
        self.assertGreater(clust["clustering_f1"], 0.95)
        self.assertEqual(clust["incorrect_merges"], 0)
        self.assertEqual(clust["incorrect_splits"], 0)
        self.assertIn("singleton_identity", per_cond)
        self.assertEqual(per_cond["singleton_identity"]["noise_percentage"], 100.0)


if __name__ == "__main__":
    unittest.main()
