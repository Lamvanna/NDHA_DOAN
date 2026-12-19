"""
MEKONG FOOD AI - Model Architectures for Food Recognition
Supports MobileNetV3 (Primary), ResNet-18, and EfficientNet-B0 for benchmark comparison.
"""

import torch
import torch.nn as nn
from torchvision import models


class MekongMobileNetV3(nn.Module):
    """
    MobileNetV3-Small architecture optimized for mobile inference.
    Fast, lightweight (~2.5M params), high accuracy on edge devices.
    """
    def __init__(self, num_classes=25, pretrained=True):
        super(MekongMobileNetV3, self).__init__()
        weights = models.MobileNet_V3_Small_Weights.DEFAULT if pretrained else None
        self.backbone = models.mobilenet_v3_small(weights=weights)
        
        # Replace the final classifier layer
        in_features = self.backbone.classifier[3].in_features
        self.backbone.classifier[3] = nn.Sequential(
            nn.Dropout(p=0.3),
            nn.Linear(in_features, num_classes)
        )
        self.architecture_name = "MobileNetV3-Small"
        self.num_classes = num_classes

    def forward(self, x):
        return self.backbone(x)


class MekongResNet18(nn.Module):
    """
    ResNet-18 architecture for baseline comparison.
    Standard residual learning benchmark (~11.7M params).
    """
    def __init__(self, num_classes=25, pretrained=True):
        super(MekongResNet18, self).__init__()
        weights = models.ResNet18_Weights.DEFAULT if pretrained else None
        self.backbone = models.resnet18(weights=weights)
        in_features = self.backbone.fc.in_features
        self.backbone.fc = nn.Sequential(
            nn.Dropout(p=0.3),
            nn.Linear(in_features, num_classes)
        )
        self.architecture_name = "ResNet-18"
        self.num_classes = num_classes

    def forward(self, x):
        return self.backbone(x)


class MekongEfficientNetB0(nn.Module):
    """
    EfficientNet-B0 architecture for compound scaling comparison (~5.3M params).
    High parameter efficiency and top accuracy.
    """
    def __init__(self, num_classes=25, pretrained=True):
        super(MekongEfficientNetB0, self).__init__()
        weights = models.EfficientNet_B0_Weights.DEFAULT if pretrained else None
        self.backbone = models.efficientnet_b0(weights=weights)
        in_features = self.backbone.classifier[1].in_features
        self.backbone.classifier[1] = nn.Sequential(
            nn.Dropout(p=0.3),
            nn.Linear(in_features, num_classes)
        )
        self.architecture_name = "EfficientNet-B0"
        self.num_classes = num_classes

    def forward(self, x):
        return self.backbone(x)


def build_model(arch="mobilenetv3", num_classes=25, pretrained=True):
    """
    Factory function to initialize model by name.
    """
    arch = arch.lower()
    if "mobilenet" in arch:
        return MekongMobileNetV3(num_classes=num_classes, pretrained=pretrained)
    elif "resnet" in arch:
        return MekongResNet18(num_classes=num_classes, pretrained=pretrained)
    elif "efficientnet" in arch:
        return MekongEfficientNetB0(num_classes=num_classes, pretrained=pretrained)
    else:
        raise ValueError(f"Unknown architecture: {arch}. Choose from mobilenetv3, resnet18, efficientnetb0.")
