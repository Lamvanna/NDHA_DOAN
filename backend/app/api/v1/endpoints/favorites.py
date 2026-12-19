"""
MEKONG FOOD AI - Favorites Endpoints
GET    /api/favorites
POST   /api/favorites/{food_id}
DELETE /api/favorites/{food_id}
"""

from typing import List
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session, joinedload, selectinload
from app.db.session import get_db
from app.models.models import Favorite, Food, User
from app.schemas.schemas import FoodListItem, FavoriteToggleResponse
from app.api.deps import get_current_user

router = APIRouter()


@router.get("", response_model=List[FoodListItem])
def get_user_favorites(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Lấy danh sách các món ăn đã lưu vào mục yêu thích của người dùng."""
    fav_records = db.query(Favorite).filter(Favorite.user_id == current_user.id).all()
    food_ids = [f.food_id for f in fav_records]

    if not food_ids:
        return []

    foods = db.query(Food).options(
        joinedload(Food.category),
        joinedload(Food.province),
        selectinload(Food.images),
    ).filter(Food.id.in_(food_ids)).all()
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
            province_name=f.province.name if f.province else None,
            primary_image=prim_img,
            is_favorite=True
        ))
    return result


@router.post("/{food_id}", response_model=FavoriteToggleResponse)
def toggle_favorite(
    food_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Bật / tắt lưu yêu thích cho món ăn."""
    food = db.query(Food).filter(Food.id == food_id).first()
    if not food:
        raise HTTPException(status_code=404, detail="Không tìm thấy món ăn.")

    existing_fav = db.query(Favorite).filter(
        Favorite.user_id == current_user.id,
        Favorite.food_id == food_id
    ).first()

    if existing_fav:
        db.delete(existing_fav)
        db.commit()
        return FavoriteToggleResponse(
            food_id=food_id,
            is_favorite=False,
            message=f"Đã bỏ '{food.name}' khỏi danh sách yêu thích."
        )
    else:
        new_fav = Favorite(user_id=current_user.id, food_id=food_id)
        db.add(new_fav)
        db.commit()
        return FavoriteToggleResponse(
            food_id=food_id,
            is_favorite=True,
            message=f"Đã thêm '{food.name}' vào danh sách yêu thích."
        )


@router.delete("/{food_id}", response_model=FavoriteToggleResponse)
def remove_favorite(
    food_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Xóa món ăn khỏi danh sách yêu thích."""
    fav = db.query(Favorite).filter(
        Favorite.user_id == current_user.id,
        Favorite.food_id == food_id
    ).first()
    if not fav:
        raise HTTPException(status_code=404, detail="Món ăn này chưa có trong danh sách yêu thích.")

    db.delete(fav)
    db.commit()
    return FavoriteToggleResponse(
        food_id=food_id,
        is_favorite=False,
        message="Đã xóa khỏi danh sách yêu thích."
    )
