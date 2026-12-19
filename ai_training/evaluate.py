
"""
MEKONG FOOD AI - Model Evaluation & Benchmark Comparison
Compares MobileNetV3-Small, ResNet-18, and EfficientNet-B0 on Top-1, Top-3 Accuracy,
Parameter Count, Model File Size, and Inference Latency (ms).
"""

import os
import sys
import json
import time
import torch
import torch.nn as nn
from torchvision import datasets, transforms
from torch.utils.data import DataLoader

CURRENT_DIR = os.path.dirname(os.path.abspath(__file__))
if CURRENT_DIR not in sys.path:
    sys.path.append(CURRENT_DIR)

from models.architectures import build_model


def benchmark_model(arch, test_loader, num_classes=25, weights_path=None):
    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    model = build_model(arch=arch, num_classes=num_classes, pretrained=False)

    if weights_path and os.path.exists(weights_path):
        checkpoint = torch.load(weights_path, map_location=device, weights_only=False)
        if "model_state_dict" in checkpoint:
            model.load_state_dict(checkpoint["model_state_dict"])
        else:
            model.load_state_dict(checkpoint)

    model = model.to(device)
    model.eval()

    # Parameter count
    param_count = sum(p.numel() for p in model.parameters())

    # Inference latency benchmark (average over 50 samples)
    dummy_input = torch.randn(1, 3, 224, 224).to(device)
    # Warmup
    for _ in range(10):
        _ = model(dummy_input)

    latencies = []
    for _ in range(50):
        t0 = time.perf_counter()
        with torch.no_grad():
            _ = model(dummy_input)
        latencies.append((time.perf_counter() - t0) * 1000.0) # in ms
    avg_latency_ms = sum(latencies) / len(latencies)

    # Evaluate on test set
    top1_correct = 0
    top3_correct = 0
    total = 0

    with torch.no_grad():
        for inputs, targets in test_loader:
            inputs, targets = inputs.to(device), targets.to(device)
            outputs = model(inputs)

            # Top 1 & Top 3
            _, preds = outputs.topk(3, 1, True, True)
            targets_expanded = targets.view(-1, 1).expand_as(preds)

            correct = preds.eq(targets_expanded)
            top1_correct += correct[:, :1].sum().item()
            top3_correct += correct[:, :3].sum().item()
            total += targets.size(0)

    top1_acc = (top1_correct / total * 100.0) if total > 0 else 0.0
    top3_acc = (top3_correct / total * 100.0) if total > 0 else 0.0

    # Approximate model size on disk (or in memory)
    size_mb = (param_count * 4) / (1024 * 1024)

    return {
        "architecture": arch,
        "parameters": param_count,
        "size_mb": round(size_mb, 2),
        "latency_ms": round(avg_latency_ms, 2),
        "top1_acc": round(top1_acc, 2),
        "top3_acc": round(top3_acc, 2),
        "total_test_samples": total
    }


def run_full_comparison():
    print("=== MEKONG FOOD AI - MODEL BENCHMARK COMPARISON ===")
    test_dir = os.path.join(CURRENT_DIR, "dataset", "test")
    test_transform = transforms.Compose([
        transforms.Resize((224, 224)),
        transforms.ToTensor(),
        transforms.Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225])
    ])

    test_dataset = datasets.ImageFolder(test_dir, transform=test_transform)
    test_loader = DataLoader(test_dataset, batch_size=16, shuffle=False)
    num_classes = len(test_dataset.classes)

    weights_dir = os.path.join(CURRENT_DIR, "weights")
    architectures = ["mobilenetv3", "resnet18", "efficientnetb0"]
    results = []

    for arch in architectures:
        weights_file = os.path.join(weights_dir, f"{arch}_mekong.pt")
        print(f"Benchmarking {arch}...")
        metrics = benchmark_model(arch, test_loader, num_classes=num_classes, weights_path=weights_file)
        results.append(metrics)
        print(f"  {arch}: Top-1={metrics['top1_acc']}%, Top-3={metrics['top3_acc']}%, Latency={metrics['latency_ms']}ms, Size={metrics['size_mb']}MB")

    report_path = os.path.join(weights_dir, "model_comparison_report.json")
    with open(report_path, "w", encoding="utf-8") as f:
        json.dump(results, f, indent=2, ensure_ascii=False)

    print(f"\nBenchmark report written to: {report_path}")
    return results


if __name__ == "__main__":
    run_full_comparison()
