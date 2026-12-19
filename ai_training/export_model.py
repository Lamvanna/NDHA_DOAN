"""
MEKONG FOOD AI - Model Exporter (TorchScript & ONNX)
Exports trained PyTorch weights for mobile app and edge server deployment.
"""

import os
import sys
import torch

CURRENT_DIR = os.path.dirname(os.path.abspath(__file__))
if CURRENT_DIR not in sys.path:
    sys.path.append(CURRENT_DIR)

from models.architectures import build_model


def export_models(arch="mobilenetv3", num_classes=25):
    weights_dir = os.path.join(CURRENT_DIR, "weights")
    checkpoint_path = os.path.join(weights_dir, f"{arch}_mekong.pt")

    device = torch.device("cpu")
    model = build_model(arch=arch, num_classes=num_classes, pretrained=False)

    if os.path.exists(checkpoint_path):
        checkpoint = torch.load(checkpoint_path, map_location=device, weights_only=False)
        if "model_state_dict" in checkpoint:
            model.load_state_dict(checkpoint["model_state_dict"])
        else:
            model.load_state_dict(checkpoint)
        print(f"Loaded weights from {checkpoint_path}")
    else:
        print(f"Warning: Checkpoint not found at {checkpoint_path}. Exporting base initialized model.")

    model.eval()
    dummy_input = torch.randn(1, 3, 224, 224, device=device)

    # 1. Export TorchScript
    torchscript_path = os.path.join(weights_dir, f"{arch}_mekong_script.pt")
    traced_script_module = torch.jit.trace(model, dummy_input)
    traced_script_module.save(torchscript_path)
    print(f"Exported TorchScript model to: {torchscript_path}")

    # 2. Export ONNX (if onnx library is available or standard torch onnx exporter)
    try:
        onnx_path = os.path.join(weights_dir, f"{arch}_mekong.onnx")
        torch.onnx.export(
            model,
            dummy_input,
            onnx_path,
            export_params=True,
            opset_version=14,
            do_constant_folding=True,
            input_names=['input_image'],
            output_names=['class_probabilities'],
            dynamic_axes={'input_image': {0: 'batch_size'}, 'class_probabilities': {0: 'batch_size'}}
        )
        print(f"Exported ONNX model to: {onnx_path}")
    except Exception as e:
        print(f"Note on ONNX export: {e}")


if __name__ == "__main__":
    export_models()
