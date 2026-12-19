"""
MEKONG FOOD AI - Model Training Pipeline
Performs Transfer Learning on MobileNetV3 (default), ResNet-18, or EfficientNet-B0
with comprehensive Data Augmentation, Top-1 & Top-3 metric tracking, and checkpoint saving.
"""

import os
import sys
import json
import time
import argparse
import torch
import torch.nn as nn
from torch.utils.data import DataLoader
from torchvision import datasets, transforms

# Add current dir to path to import models
CURRENT_DIR = os.path.dirname(os.path.abspath(__file__))
if CURRENT_DIR not in sys.path:
    sys.path.append(CURRENT_DIR)

from models.architectures import build_model


def get_data_loaders(dataset_root, batch_size=16):
    """
    Creates PyTorch data loaders with data augmentation for training and clean transform for validation.
    """
    train_transform = transforms.Compose([
        transforms.Resize((224, 224)),
        transforms.RandomResizedCrop(224, scale=(0.8, 1.0)),
        transforms.RandomHorizontalFlip(p=0.5),
        transforms.RandomRotation(degrees=15),
        transforms.ColorJitter(brightness=0.2, contrast=0.2, saturation=0.2),
        transforms.ToTensor(),
        transforms.Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225])
    ])

    val_transform = transforms.Compose([
        transforms.Resize((224, 224)),
        transforms.ToTensor(),
        transforms.Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225])
    ])

    train_dir = os.path.join(dataset_root, "train")
    val_dir = os.path.join(dataset_root, "val")

    if not os.path.exists(train_dir) or not os.path.exists(val_dir):
        raise FileNotFoundError(f"Dataset directories not found under {dataset_root}. Run dataset_generator.py first.")

    train_dataset = datasets.ImageFolder(train_dir, transform=train_transform)
    val_dataset = datasets.ImageFolder(val_dir, transform=val_transform)

    train_loader = DataLoader(train_dataset, batch_size=batch_size, shuffle=True, num_workers=0)
    val_loader = DataLoader(val_dataset, batch_size=batch_size, shuffle=False, num_workers=0)

    return train_loader, val_loader, train_dataset.classes


def calculate_topk_accuracy(output, target, topk=(1, 3)):
    """Computes precision@k for the specified values of k."""
    with torch.no_grad():
        maxk = max(topk)
        batch_size = target.size(0)

        _, pred = output.topk(maxk, 1, True, True)
        pred = pred.t()
        correct = pred.eq(target.view(1, -1).expand_as(pred))

        res = []
        for k in topk:
            correct_k = correct[:k].reshape(-1).float().sum(0, keepdim=True)
            res.append((correct_k.mul_(100.0 / batch_size)).item())
        return res


def train_model(arch="mobilenetv3", epochs=15, batch_size=16, lr=0.001):
    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    print(f"--- Training {arch.upper()} on device: {device} ---")

    dataset_root = os.path.join(CURRENT_DIR, "dataset")
    train_loader, val_loader, class_names = get_data_loaders(dataset_root, batch_size=batch_size)

    num_classes = len(class_names)
    print(f"Total culinary classes: {num_classes} ({', '.join(class_names[:5])}...)")

    model = build_model(arch=arch, num_classes=num_classes, pretrained=True)
    model = model.to(device)

    criterion = nn.CrossEntropyLoss()
    optimizer = torch.optim.AdamW(model.parameters(), lr=lr, weight_decay=1e-4)
    scheduler = torch.optim.lr_scheduler.CosineAnnealingLR(optimizer, T_max=epochs)

    weights_dir = os.path.join(CURRENT_DIR, "weights")
    os.makedirs(weights_dir, exist_ok=True)
    best_weights_path = os.path.join(weights_dir, f"{arch}_mekong.pt")

    history = {
        "architecture": arch,
        "epochs": epochs,
        "num_classes": num_classes,
        "class_names": class_names,
        "train_loss": [],
        "train_acc_top1": [],
        "val_loss": [],
        "val_acc_top1": [],
        "val_acc_top3": []
    }

    best_val_acc = 0.0
    start_time = time.time()

    for epoch in range(1, epochs + 1):
        # Training Phase
        model.train()
        running_loss = 0.0
        train_top1_sum = 0.0
        train_total = 0

        for inputs, targets in train_loader:
            inputs, targets = inputs.to(device), targets.to(device)
            optimizer.zero_grad()
            outputs = model(inputs)
            loss = criterion(outputs, targets)
            loss.backward()
            optimizer.step()

            running_loss += loss.item() * inputs.size(0)
            top1, _ = calculate_topk_accuracy(outputs, targets, topk=(1, 3))
            train_top1_sum += top1 * inputs.size(0)
            train_total += inputs.size(0)

        scheduler.step()
        epoch_train_loss = running_loss / train_total
        epoch_train_top1 = train_top1_sum / train_total

        # Validation Phase
        model.eval()
        val_running_loss = 0.0
        val_top1_sum = 0.0
        val_top3_sum = 0.0
        val_total = 0

        with torch.no_grad():
            for inputs, targets in val_loader:
                inputs, targets = inputs.to(device), targets.to(device)
                outputs = model(inputs)
                loss = criterion(outputs, targets)

                val_running_loss += loss.item() * inputs.size(0)
                top1, top3 = calculate_topk_accuracy(outputs, targets, topk=(1, 3))
                val_top1_sum += top1 * inputs.size(0)
                val_top3_sum += top3 * inputs.size(0)
                val_total += inputs.size(0)

        epoch_val_loss = val_running_loss / val_total
        epoch_val_top1 = val_top1_sum / val_total
        epoch_val_top3 = val_top3_sum / val_total

        history["train_loss"].append(round(epoch_train_loss, 4))
        history["train_acc_top1"].append(round(epoch_train_top1, 2))
        history["val_loss"].append(round(epoch_val_loss, 4))
        history["val_acc_top1"].append(round(epoch_val_top1, 2))
        history["val_acc_top3"].append(round(epoch_val_top3, 2))

        print(f"Epoch [{epoch:02d}/{epochs:02d}] "
              f"Train Loss: {epoch_train_loss:.4f} Acc: {epoch_train_top1:.2f}% | "
              f"Val Loss: {epoch_val_loss:.4f} Top1: {epoch_val_top1:.2f}% Top3: {epoch_val_top3:.2f}%")

        if epoch_val_top1 > best_val_acc or epoch == 1:
            best_val_acc = epoch_val_top1
            checkpoint = {
                "epoch": epoch,
                "architecture": arch,
                "model_state_dict": model.state_dict(),
                "class_names": class_names,
                "val_acc_top1": epoch_val_top1,
                "val_acc_top3": epoch_val_top3
            }
            torch.save(checkpoint, best_weights_path)
            print(f"  --> Saved new best checkpoint to {best_weights_path} (Top-1: {best_val_acc:.2f}%)")

    total_time = time.time() - start_time
    history["training_time_seconds"] = round(total_time, 2)
    history["best_val_acc_top1"] = round(best_val_acc, 2)

    # Save training report JSON
    history_file = os.path.join(weights_dir, f"{arch}_history.json")
    with open(history_file, "w", encoding="utf-8") as f:
        json.dump(history, f, indent=2, ensure_ascii=False)

    print(f"\nTraining completed in {total_time:.2f}s! Best Top-1 Acc: {best_val_acc:.2f}%")
    return best_weights_path, history


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Train Mekong Food AI Model")
    parser.add_argument("--arch", type=str, default="mobilenetv3", choices=["mobilenetv3", "resnet18", "efficientnetb0"])
    parser.add_argument("--epochs", type=int, default=10)
    parser.add_argument("--batch_size", type=int, default=16)
    parser.add_argument("--lr", type=float, default=0.001)
    args = parser.parse_args()

    train_model(arch=args.arch, epochs=args.epochs, batch_size=args.batch_size, lr=args.lr)
