"""
MEKONG FOOD AI - Dynamic Food Embedding Store & Cache
Indexes MobileNetV3 feature embeddings for newly added dishes in PostgreSQL
so they can be recognized immediately via vectorized Cosine Similarity without retraining.
"""

import json
import threading
from typing import Any, Dict, List, Optional

from sqlalchemy.orm import Session, joinedload

from app.models.models import Food, FoodEmbedding
from app.services.ai_inference import classifier_service

_CACHE_LOCK = threading.Lock()
_EMBEDDINGS_CACHE: Optional[List[Dict[str, Any]]] = None


def invalidate_embeddings_cache() -> None:
    global _EMBEDDINGS_CACHE
    with _CACHE_LOCK:
        _EMBEDDINGS_CACHE = None


def index_food_image_embedding(
    db: Session,
    food_id: int,
    food_image_id: Optional[int],
    image_path: str,
) -> bool:
    """Extract MobileNetV3 embedding for a food image and persist to food_embeddings."""
    vector = classifier_service.extract_embedding(image_path)
    if not vector:
        return False

    row = FoodEmbedding(
        food_id=food_id,
        food_image_id=food_image_id,
        embedding_json=json.dumps(vector),
        model_version="MobileNetV3-Mekong-v1.0",
    )
    db.add(row)
    db.commit()
    invalidate_embeddings_cache()
    return True


def get_dynamic_embeddings(db: Session) -> List[Dict[str, Any]]:
    """Return cached list of dynamic food embeddings with dish metadata."""
    global _EMBEDDINGS_CACHE
    with _CACHE_LOCK:
        if _EMBEDDINGS_CACHE is not None:
            return _EMBEDDINGS_CACHE

    rows = (
        db.query(FoodEmbedding)
        .options(joinedload(FoodEmbedding.food).joinedload(Food.province))
        .all()
    )
    entries: List[Dict[str, Any]] = []
    for row in rows:
        food = row.food
        if not food:
            continue
        try:
            vec = json.loads(row.embedding_json)
        except Exception:
            continue
        entries.append({
            "food_id": food.id,
            "class_label": food.ai_class_label,
            "name_vn": food.name,
            "name_khmer": food.khmer_name or "",
            "province_name": food.province.name if food.province else "",
            "slug": food.slug,
            "embedding": vec,
        })

    with _CACHE_LOCK:
        _EMBEDDINGS_CACHE = entries
    return entries
