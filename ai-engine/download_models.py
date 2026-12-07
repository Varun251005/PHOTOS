
from pathlib import Path
from huggingface_hub import hf_hub_download

MODEL_DIR = Path("models/buffalo_l")
MODEL_DIR.mkdir(parents=True, exist_ok=True)

REPO_ID = "globalnebula/insightface-buffalo-l-onnx"

FILES = [
    "scrfd_10g.onnx",
    "arcface_w600k_r50.onnx",
]

for filename in FILES:
    print(f"\nDownloading: {filename}")

    path = hf_hub_download(
        repo_id=REPO_ID,
        filename=filename,
        local_dir=str(MODEL_DIR),
    )

    print(f"Downloaded to: {path}")

print("\nModel downloads completed!")

for file in MODEL_DIR.glob("*.onnx"):
    print(f"{file.name}: {file.stat().st_size / (1024 * 1024):.2f} MB")
