
from pathlib import Path
import onnx
import onnxruntime as ort

MODEL_DIR = Path("models/buffalo_l")

MODELS = [
    "scrfd_10g.onnx",
    "arcface_w600k_r50.onnx",
]

print("ONNX Runtime:", ort.__version__)
print("Available providers:", ort.get_available_providers())

for filename in MODELS:
    model_path = MODEL_DIR / filename

    print("\n" + "=" * 55)
    print("Model:", filename)

    if not model_path.exists():
        print("ERROR: Model file not found")
        continue

    try:
        # Check ONNX graph
        onnx.checker.check_model(str(model_path))
        print("ONNX graph validation: PASSED")

        # Load model using CPU
        session = ort.InferenceSession(
            str(model_path),
            providers=["CPUExecutionProvider"],
        )

        print("CPU session creation: PASSED")

        print("\nInputs:")
        for item in session.get_inputs():
            print(
                f"Name: {item.name}, "
                f"Shape: {item.shape}, "
                f"Type: {item.type}"
            )

        print("\nOutputs:")
        for item in session.get_outputs():
            print(
                f"Name: {item.name}, "
                f"Shape: {item.shape}, "
                f"Type: {item.type}"
            )

    except Exception as error:
        print("VALIDATION FAILED:", error)

print("\nValidation process completed.")

