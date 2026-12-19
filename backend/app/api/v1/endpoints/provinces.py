"""
MEKONG FOOD AI - Provinces Endpoints (13 Tỉnh ĐBSCL)
GET /api/provinces
GET /api/provinces/{id}/foods
"""

from typing import List
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy import func
from sqlalchemy.orm import Session, joinedload, selectinload
from app.db.session import get_db
from app.models.models import Province, Food
from app.schemas.schemas import ProvinceResponse, FoodListItem

router = APIRouter()


@router.get("", response_model=List[ProvinceResponse])
def get_provinces(db: Session = Depends(get_db)):
    """Danh sách 13 tỉnh thành ĐBSCL kèm số lượng món đặc sản."""
    provinces = db.query(Province).all()
    counts = dict(
        db.query(Food.province_id, func.count(Food.id))
        .group_by(Food.province_id)
        .all()
    )
    result = []
    for p in provinces:
        count = counts.get(p.id, 0)
        result.append(ProvinceResponse(
            id=p.id,
            name=p.name,
            slug=p.slug,
            region=p.region,
            specialty_overview=p.specialty_overview,
            foods_count=count
        ))
    return result


@router.get("/{id}/foods", response_model=List[FoodListItem])
def get_province_foods(id: int, db: Session = Depends(get_db)):
    """Danh sách món ăn thuộc một tỉnh thành cụ thể."""
    province = db.query(Province).filter(Province.id == id).first()
    if not province:
        raise HTTPException(status_code=404, detail="Không tìm thấy tỉnh thành.")

    foods = db.query(Food).options(
        joinedload(Food.category),
        selectinload(Food.images),
    ).filter(Food.province_id == id).all()
    result = []
    for f in foods:
        prim_img = next((img.image_url for img in f.images if img.is_primary), None)
        if not prim_img:
            prim_img = f"/uploads/foods/{f.slug}.jpg"

        result.append(FoodListItem(
            id=f.id,
            name=f.name,
            khmer_name=f.khmer_name,
            slug=f.slug,
            ai_class_label=f.ai_class_label,
            short_description=f.short_description,
            price_range=f.price_range,
            is_khmer_specialty=f.is_khmer_specialty,
            is_featured=f.is_featured,
            view_count=f.view_count,
            recognition_count=f.recognition_count,
            category_id=f.category_id,
            category_name=f.category.name if f.category else None,
            province_id=f.province_id,
            province_name=province.name,
            primary_image=prim_img,
            is_favorite=False
        ))
    return result
