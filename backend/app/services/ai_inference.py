"""
MEKONG FOOD AI - Real Computer Vision Inference Service
Loads trained MobileNetV3 model and evaluates food images via PyTorch.
Computes real softmax confidence scores, Top-3 predictions, and latency.
"""

import os
import sys
import json
import time
from typing import Dict, Any, List, Optional, Tuple
from PIL import Image, ImageOps
import torch
import torch.nn as nn
import torch.nn.functional as F
from torchvision import transforms

# Ensure ai_training models can be imported
BACKEND_DIR = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROJECT_ROOT = os.path.dirname(BACKEND_DIR)
AI_TRAINING_DIR = os.path.join(PROJECT_ROOT, "ai_training")

if AI_TRAINING_DIR not in sys.path:
    sys.path.append(AI_TRAINING_DIR)

try:
    from models.architectures import build_model
except ImportError:
    from ai_training.models.architectures import build_model


class MekongFoodClassifier:
    """
    Singleton AI Inference Engine for Mekong Food Recognition.
    """
    _instance = None

    def __new__(cls, *args, **kwargs):
        if not cls._instance:
            cls._instance = super(MekongFoodClassifier, cls).__new__(cls)
            cls._instance._initialized = False
        return cls._instance

    def __init__(self, weights_path: str = None):
        if getattr(self, "_initialized", False):
            return

        self.device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
        self.weights_path = weights_path or os.path.join(AI_TRAINING_DIR, "weights", "mobilenetv3_mekong.pt")
        self.classes_json_path = os.path.join(AI_TRAINING_DIR, "classes.json")
        
        # Load classes dictionary
        self.classes_meta = {}
        if os.path.exists(self.classes_json_path):
            with open(self.classes_json_path, "r", encoding="utf-8") as f:
                data = json.load(f)
                for c in data.get("classes", []):
                    self.classes_meta[c["label"]] = c

        self.class_names = []
        self.model = None
        self.load_model()

        # Image transform pipeline
        self.transform = transforms.Compose([
            transforms.Resize((224, 224)),
            transforms.ToTensor(),
            transforms.Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225])
        ])

        self._initialized = True
        print(f"[AI Service] Initialized MekongFoodClassifier on device: {self.device}")

    def load_model(self):
        if not os.path.exists(self.weights_path):
            print(f"[AI Service] Warning: Weights file not found at {self.weights_path}. Model will use base initial state.")
            self.class_names = list(self.classes_meta.keys()) if self.classes_meta else [f"food_{i}" for i in range(25)]
            self.model = build_model(arch="mobilenetv3", num_classes=len(self.class_names), pretrained=True)
            self.model.to(self.device)
            self.model.eval()
            return

        checkpoint = torch.load(self.weights_path, map_location=self.device, weights_only=False)
        if isinstance(checkpoint, dict) and "class_names" in checkpoint:
            self.class_names = checkpoint["class_names"]
        else:
            self.class_names = list(self.classes_meta.keys())

        num_classes = len(self.class_names)
        self.model = build_model(arch="mobilenetv3", num_classes=num_classes, pretrained=False)

        if isinstance(checkpoint, dict) and "model_state_dict" in checkpoint:
            self.model.load_state_dict(checkpoint["model_state_dict"])
        elif isinstance(checkpoint, dict):
            self.model.load_state_dict(checkpoint)

        self.model.to(self.device)
        self.model.eval()
        print(f"[AI Service] Successfully loaded weights from {self.weights_path} with {num_classes} classes.")

    def _build_tta_batch(self, pil_image: Image.Image) -> torch.Tensor:
        w, h = pil_image.size
        crop_side = int(min(w, h) * 0.85)
        left = max(0, (w - crop_side) // 2)
        top = max(0, (h - crop_side) // 2)
        center_crop = pil_image.crop((left, top, left + crop_side, top + crop_side)) if crop_side >= 64 else pil_image
        flipped = pil_image.transpose(Image.FLIP_LEFT_RIGHT)
        return torch.stack([
            self.transform(pil_image),
            self.transform(center_crop),
            self.transform(flipped),
        ]).to(self.device)

    def _forward_embedding_and_probs(self, batch: torch.Tensor) -> Tuple[torch.Tensor, torch.Tensor]:
        """Single forward pass yielding both L2-normalized feature embedding and class probabilities."""
        backbone = getattr(self.model, "backbone", None)
        if backbone is not None and hasattr(backbone, "features") and hasattr(backbone, "classifier"):
            feat = backbone.features(batch)
            feat = backbone.avgpool(feat)
            feat = torch.flatten(feat, 1)
            # classifier[0..2] produces the 1024-d representation prior to the final linear head
            emb = backbone.classifier[0](feat)
            emb = backbone.classifier[1](emb)
            emb = backbone.classifier[2](emb)
            logits = backbone.classifier[3](emb)
            mean_emb = F.normalize(emb.mean(dim=0), p=2, dim=0)
            probs = torch.softmax(logits, dim=1).mean(dim=0)
            return mean_emb, probs

        logits = self.model(batch)
        probs = torch.softmax(logits, dim=1).mean(dim=0)
        return F.normalize(logits.mean(dim=0), p=2, dim=0), probs

    def extract_embedding(self, image_path: str) -> Optional[List[float]]:
        """Extracts an L2-normalized MobileNetV3 feature embedding vector from a food image."""
        if not os.path.exists(image_path):
            return None
        try:
            with Image.open(image_path) as img:
                pil_image = ImageOps.exif_transpose(img).convert("RGB")
                if pil_image.width < 32 or pil_image.height < 32:
                    return None
                batch = self._build_tta_batch(pil_image)
            with torch.inference_mode():
                mean_emb, _ = self._forward_embedding_and_probs(batch)
            return [round(float(v), 6) for v in mean_emb.cpu().tolist()]
        except Exception:
            return None

    def predict(
        self,
        image_path: str,
        confidence_threshold: float = 0.35,
        dynamic_embeddings: Optional[List[Dict[str, Any]]] = None,
    ) -> Dict[str, Any]:
        """
        Runs real PyTorch inference on the provided image file.
        Returns:
            status: SUCCESS, LOW_CONFIDENCE, or INVALID_IMAGE
            confidence_score: float (0.0 to 1.0)
            percentage: string (e.g. '98.5%')
            top_predictions: list of top 3 classes with probabilities
            inference_time_ms: latency in ms
        """
        if not os.path.exists(image_path):
            return {
                "status": "INVALID_IMAGE",
                "message": "Không tìm thấy tập tin hình ảnh.",
                "confidence_score": 0.0,
                "percentage": "0.0%",
                "inference_time_ms": 0.0,
                "model_version": "MobileNetV3-Mekong-v1.0",
                "top_predictions": []
            }

        try:
            pil_image = Image.open(image_path)
            pil_image = ImageOps.exif_transpose(pil_image).convert("RGB")
            if pil_image.width < 32 or pil_image.height < 32:
                return {
                    "status": "INVALID_IMAGE",
                    "message": "Kích thước ảnh quá nhỏ, vui lòng chọn ảnh rõ nét hơn.",
                    "confidence_score": 0.0,
                    "percentage": "0.0%",
                    "inference_time_ms": 0.0,
                    "model_version": "MobileNetV3-Mekong-v1.0",
                    "top_predictions": []
                }
        except Exception as e:
            return {
                "status": "INVALID_IMAGE",
                "message": f"Hình ảnh không hợp lệ hoặc bị hỏng ({str(e)}). Vui lòng thử lại với ảnh khác.",
                "confidence_score": 0.0,
                "percentage": "0.0%",
                "inference_time_ms": 0.0,
                "model_version": "MobileNetV3-Mekong-v1.0",
                "top_predictions": []
            }

        # Test-Time Augmentation (TTA): original + center crop + horizontal flip for robust camera predictions
        t_start = time.perf_counter()
        batch = self._build_tta_batch(pil_image)

        with torch.inference_mode():
            query_emb, probabilities = self._forward_embedding_and_probs(batch)

        # 1. Trained 25-class candidates
        candidates_by_label: Dict[str, Dict[str, Any]] = {}
        top_k_trained = min(5, len(self.class_names))
        top_probs, top_indices = torch.topk(probabilities, k=top_k_trained)
        trained_label_set = set(self.class_names)

        for prob, idx in zip(top_probs, top_indices):
            prob_float = float(prob.item())
            class_label = self.class_names[idx.item()]
            meta = self.classes_meta.get(class_label, {})
            candidates_by_label[class_label] = {
                "class_label": class_label,
                "class_name_vn": meta.get("name_vn", class_label),
                "name_khmer": meta.get("name_khmer", ""),
                "province_name": meta.get("province", ""),
                "slug": meta.get("slug", class_label),
                "probability": round(prob_float, 4),
                "percentage": f"{prob_float * 100.0:.1f}%",
                "source": "classifier",
            }

        # 2. Vectorized Cosine Similarity against dynamic food embeddings (O(1) matrix multiply, <1ms)
        if dynamic_embeddings:
            valid_entries = [e for e in dynamic_embeddings if e.get("embedding") and len(e["embedding"]) == query_emb.shape[0]]
            if valid_entries:
                emb_matrix = torch.tensor(
                    [e["embedding"] for e in valid_entries],
                    dtype=query_emb.dtype,
                    device=self.device,
                )
                emb_matrix = F.normalize(emb_matrix, p=2, dim=1)
                sims = torch.mv(emb_matrix, query_emb).cpu().tolist()

                best_per_label: Dict[str, Tuple[float, Dict[str, Any]]] = {}
                for sim, entry in zip(sims, valid_entries):
                    lbl = entry["class_label"]
                    if lbl in trained_label_set:
                        continue  # Trained classes already use calibrated softmax head
                    if lbl not in best_per_label or sim > best_per_label[lbl][0]:
                        best_per_label[lbl] = (float(sim), entry)

                for lbl, (sim, entry) in best_per_label.items():
                    if sim >= 0.42:
                        score = max(0.0, min(0.98, sim))
                        candidates_by_label[lbl] = {
                            "class_label": lbl,
                            "class_name_vn": entry.get("name_vn", lbl),
                            "name_khmer": entry.get("name_khmer", ""),
                            "province_name": entry.get("province_name", ""),
                            "slug": entry.get("slug", lbl),
                            "probability": round(score, 4),
                            "percentage": f"{score * 100.0:.1f}%",
                            "source": "embedding",
                        }

        t_end = time.perf_counter()
        latency_ms = round((t_end - t_start) * 1000.0, 2)

        ranked = sorted(candidates_by_label.values(), key=lambda c: c["probability"], reverse=True)[:3]
        top_predictions: List[Dict[str, Any]] = []
        for rank, item in enumerate(ranked, start=1):
            top_predictions.append({
                "rank": rank,
                "class_label": item["class_label"],
                "class_name_vn": item["class_name_vn"],
                "name_khmer": item["name_khmer"],
                "province_name": item["province_name"],
                "slug": item["slug"],
                "probability": item["probability"],
                "percentage": item["percentage"],
            })

        best_prediction = top_predictions[0]
        best_confidence = best_prediction["probability"]

        # Check threshold
        if best_confidence < confidence_threshold:
            status = "LOW_CONFIDENCE"
            message = "Độ tin cậy nhận dạng thấp. Món ăn có thể không thuộc tập dữ liệu đặc sản Đồng bằng sông Cửu Long hoặc ảnh bị mờ/ngược sáng."
        else:
            status = "SUCCESS"
            message = f"Nhận dạng thành công: {best_prediction['class_name_vn']} ({best_prediction['percentage']})"

        return {
            "status": status,
            "message": message,
            "confidence_score": round(best_confidence, 4),
            "percentage": best_prediction["percentage"],
            "inference_time_ms": latency_ms,
            "model_version": "MobileNetV3-Mekong-v1.0",
            "top_predictions": top_predictions
        }


# Singleton accessor
classifier_service = MekongFoodClassifier()
