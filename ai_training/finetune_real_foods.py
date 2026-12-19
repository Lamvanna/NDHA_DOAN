"""
Fine-tune MobileNetV3-Small on real Mekong & Khmer food photos
stored in backend/uploads/foods (<slug>.jpg and <slug>-2.jpg),
saving weights directly to ai_training/weights/mobilenetv3_mekong.pt.
"""

import json
import os
import sys
import time
from PIL import Image
import torch
import torch.nn as nn
from torch.utils.data import Dataset, DataLoader
from torchvision import transforms

CURRENT_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_ROOT = os.path.dirname(CURRENT_DIR)
if CURRENT_DIR not in sys.path:
    sys.path.insert(0, CURRENT_DIR)

from models.architectures import build_model


class RealFoodAugmentedDataset(Dataset):
    def __init__(self, samples, transform, repeats=24):
        self.samples = samples  # list of (Image.Image, class_idx)
        self.transform = transform
        self.repeats = repeats

    def __len__(self):
        return len(self.samples) * self.repeats

    def __getitem__(self, idx):
        img, label = self.samples[idx % len(self.samples)]
        return self.transform(img), label


def main():
    classes_path = os.path.join(CURRENT_DIR, "classes.json")
    foods_dir = os.path.join(PROJECT_ROOT, "backend", "uploads", "foods")
    weights_path = os.path.join(CURRENT_DIR, "weights", "mobilenetv3_mekong.pt")

    with open(classes_path, "r", encoding="utf-8") as f:
        classes = json.load(f)["classes"]

    class_names = sorted([c["label"] for c in classes])
    label_to_idx = {name: i for i, name in enumerate(class_names)}

    train_samples = []
    eval_samples = []
    for c in classes:
        idx = label_to_idx[c["label"]]
        slug = c["slug"]
        for suffix in (".jpg", "-2.jpg"):
            path = os.path.join(foods_dir, f"{slug}{suffix}")
            if os.path.exists(path):
                img = Image.open(path).convert("RGB")
                train_samples.append((img, idx))
                eval_samples.append((img, idx, f"{slug}{suffix}", c["label"]))

    print(f"Loaded {len(train_samples)} real food images across {len(class_names)} classes.")

    train_transform = transforms.Compose([
        transforms.RandomResizedCrop(224, scale=(0.6, 1.0)),
        transforms.RandomHorizontalFlip(p=0.5),
        transforms.RandomRotation(degrees=20),
        transforms.ColorJitter(brightness=0.25, contrast=0.25, saturation=0.25, hue=0.03),
        transforms.RandomPerspective(distortion_scale=0.15, p=0.25),
        transforms.ToTensor(),
        transforms.Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225]),
    ])

    eval_transform = transforms.Compose([
        transforms.Resize((224, 224)),
        transforms.ToTensor(),
        transforms.Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225]),
    ])

    dataset = RealFoodAugmentedDataset(train_samples, train_transform, repeats=16)
    loader = DataLoader(dataset, batch_size=32, shuffle=True, num_workers=0)

    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    model = build_model(arch="mobilenetv3", num_classes=len(class_names), pretrained=True).to(device)

    criterion = nn.CrossEntropyLoss(label_smoothing=0.06)
    optimizer = torch.optim.AdamW(model.parameters(), lr=6e-4, weight_decay=1e-4)
    epochs = 14
    scheduler = torch.optim.lr_scheduler.CosineAnnealingLR(optimizer, T_max=epochs)

    t0 = time.time()
    best_acc = 0.0
    for epoch in range(1, epochs + 1):
        model.train()
        running_loss = 0.0
        for x, y in loader:
            x, y = x.to(device), y.to(device)
            optimizer.zero_grad()
            out = model(x)
            loss = criterion(out, y)
            loss.backward()
            optimizer.step()
            running_loss += loss.item() * x.size(0)
        scheduler.step()

        # Quick eval on original clean photos
        model.eval()
        top1_ok = 0
        top3_ok = 0
        with torch.no_grad():
            for img, idx, _, _ in eval_samples:
                x = eval_transform(img).unsqueeze(0).to(device)
                logits = model(x)
                _, preds = logits.topk(3, dim=1)
                p_list = preds[0].tolist()
                if p_list[0] == idx:
                    top1_ok += 1
                if idx in p_list:
                    top3_ok += 1

        top1 = top1_ok * 100.0 / len(eval_samples)
        top3 = top3_ok * 100.0 / len(eval_samples)
        print(f"Epoch {epoch:02d}/{epochs} | Loss={running_loss/len(dataset):.4f} | Top1={top1:.1f}% | Top3={top3:.1f}%")

        if top1 >= best_acc:
            best_acc = top1
            torch.save({
                "epoch": epoch,
                "architecture": "mobilenetv3",
                "model_state_dict": model.state_dict(),
                "class_names": class_names,
                "val_acc_top1": top1,
                "val_acc_top3": top3,
            }, weights_path)

    print(f"Finished in {time.time() - t0:.1f}s | Best Top1={best_acc:.1f}% | Saved to {weights_path}")


if __name__ == "__main__":
    main()
