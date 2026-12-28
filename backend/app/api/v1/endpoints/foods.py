"""
MEKONG FOOD AI - Foods Management & Exploration Endpoints
GET    /api/foods
GET    /api/foods/{id}
GET    /api/foods/{id}/related
POST   /api/foods (Admin)
PUT    /api/foods/{id} (Admin)
DELETE /api/foods/{id} (Admin)
"""

from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session, joinedload, selectinload
from sqlalchemy import or_, desc
from app.db.session import get_db
from app.models.models import Food, FoodImage, FoodEmbedding, Category, Province, Favorite, FoodIngredient, Ingredient, User
from app.schemas.schemas import FoodListItem, FoodDetail, FoodCreate, FoodUpdate, FoodImageResponse, IngredientResponse
from app.api.deps import get_current_user_optional, get_current_admin
from app.services.activity_log import log_activity
from app.services.embedding_store import invalidate_embeddings_cache

router = APIRouter()


@router.get("", response_model=List[FoodListItem])
def get_foods(
    search: Optional[str] = Query(None, description="Từ khóa tìm kiếm theo tên hoặc mô tả"),
    ingredient: Optional[str] = Query(None, description="Tìm kiếm hoặc lọc theo nguyên liệu"),
    category_id: Optional[int] = Query(None, description="Lọc theo danh mục"),
    province_id: Optional[int] = Query(None, description="Lọc theo tỉnh thành"),
    is_khmer_specialty: Optional[bool] = Query(None, description="Lọc món ăn Khmer Nam Bộ"),
    is_featured: Optional[bool] = Query(None, description="Lọc món ăn nổi bật"),
    sort_by: Optional[str] = Query("popular", description="popular, new, name_asc"),
    skip: int = Query(0, ge=0),
    limit: int = Query(50, ge=1, le=100),
    db: Session = Depends(get_db),
    current_user: Optional[User] = Depends(get_current_user_optional)
):
    """Danh sách món ăn với bộ lọc đa năng và tìm kiếm."""
    query = db.query(Food)

    if search:
        search_term = f"%{search}%"
        matching_ing_food_subq = (
            db.query(FoodIngredient.food_id)
            .join(Ingredient)
            .filter(Ingredient.name.ilike(search_term))
        )
        query = query.filter(
            or_(
                Food.name.ilike(search_term),
                Food.khmer_name.ilike(search_term),
                Food.short_description.ilike(search_term),
                Food.flavor_profile.ilike(search_term),
                Food.id.in_(matching_ing_food_subq)
            )
        )

    if ingredient:
        ing_term = f"%{ingredient}%"
        matching_food_subq = (
            db.query(FoodIngredient.food_id)
            .join(Ingredient)
            .filter(Ingredient.name.ilike(ing_term))
        )
        query = query.filter(Food.id.in_(matching_food_subq))

    if category_id:
        if category_id == 3:
            query = query.filter(or_(Food.category_id == 3, Food.is_khmer_specialty == True))
        else:
            query = query.filter(Food.category_id == category_id)

    if province_id:
        query = query.filter(Food.province_id == province_id)

    if is_khmer_specialty is not None:
        query = query.filter(Food.is_khmer_specialty == is_khmer_specialty)

    if is_featured is not None:
        query = query.filter(Food.is_featured == is_featured)

    # Sorting
    if sort_by == "popular":
        query = query.order_by(desc(Food.recognition_count), desc(Food.view_count))
    elif sort_by == "new":
        query = query.order_by(desc(Food.created_at))
    elif sort_by == "name_asc":
        query = query.order_by(Food.name.asc())
    else:
        query = query.order_by(Food.id.asc())

    foods = query.options(
        joinedload(Food.category),
        joinedload(Food.province),
        selectinload(Food.images),
    ).offset(skip).limit(limit).all()

    # Collect user favorite IDs if logged in
    user_fav_ids = set()
    if current_user:
        favs = db.query(Favorite.food_id).filter(Favorite.user_id == current_user.id).all()
        user_fav_ids = {f[0] for f in favs}

    result = []
    for f in foods:
        # Primary image
        prim_img = next((img.image_url for img in f.images if img.is_primary), None)
        if not prim_img and f.images:
            prim_img = f.images[0].image_url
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
            is_favorite=(f.id in user_fav_ids)
        ))

    return result


@router.get("/{id}", response_model=FoodDetail)
def get_food_detail(
    id: int,
    db: Session = Depends(get_db),
    current_user: Optional[User] = Depends(get_current_user_optional)
):
    """Chi tiết đầy đủ món ăn: mô tả, văn hóa, cách chế biến, nguyên liệu, hình ảnh."""
    food = db.query(Food).options(
        joinedload(Food.category),
        joinedload(Food.province),
        selectinload(Food.images),
        selectinload(Food.food_ingredients).joinedload(FoodIngredient.ingredient),
    ).filter(Food.id == id).first()
    if not food:
        raise HTTPException(status_code=404, detail="Không tìm thấy món ăn yêu cầu.")

    # Increment view count
    food.view_count += 1
    db.commit()

    # Check favorite
    is_fav = False
    if current_user:
        is_fav = db.query(Favorite).filter(Favorite.user_id == current_user.id, Favorite.food_id == food.id).first() is not None

    # Parse images (primary first)
    ordered_imgs = sorted(food.images, key=lambda img: (not img.is_primary, img.id))
    images_res = [
        FoodImageResponse(id=img.id, image_url=img.image_url, caption=img.caption, is_primary=img.is_primary)
        for img in ordered_imgs
    ]
    if not images_res:
        images_res.append(FoodImageResponse(id=0, image_url=f"/uploads/foods/{food.slug}.jpg", caption=food.name, is_primary=True))
    prim_img = images_res[0].image_url

    # Parse ingredients
    ingredients_res = []
    for fi in food.food_ingredients:
        if fi.ingredient:
            ingredients_res.append(IngredientResponse(
                id=fi.ingredient.id,
                name=fi.ingredient.name,
                type=fi.ingredient.type,
                description=fi.ingredient.description,
                quantity=fi.quantity,
                is_key_ingredient=fi.is_key_ingredient
            ))

    return FoodDetail(
        id=food.id,
        name=food.name,
        khmer_name=food.khmer_name,
        slug=food.slug,
        ai_class_label=food.ai_class_label,
        short_description=food.short_description,
        description=food.description,
        flavor_profile=food.flavor_profile,
        cooking_guide=food.cooking_guide,
        origin_history=food.origin_history,
        cultural_significance=food.cultural_significance,
        price_range=food.price_range,
        serving_style=food.serving_style,
        is_khmer_specialty=food.is_khmer_specialty,
        is_featured=food.is_featured,
        view_count=food.view_count,
        recognition_count=food.recognition_count,
        category_id=food.category_id,
        category_name=food.category.name if food.category else None,
        province_id=food.province_id,
        province_name=food.province.name if food.province else None,
        primary_image=prim_img,
        images=images_res,
        ingredients=ingredients_res,
        is_favorite=is_fav
    )


@router.get("/{id}/related", response_model=List[FoodListItem])
def get_related_foods(
    id: int,
    limit: int = Query(4, ge=1, le=10),
    db: Session = Depends(get_db)
):
    """Món ăn liên quan theo cùng danh mục hoặc cùng tỉnh thành."""
    target_food = db.query(Food).filter(Food.id == id).first()
    if not target_food:
        raise HTTPException(status_code=404, detail="Không tìm thấy món ăn.")

    related = db.query(Food).options(
        joinedload(Food.category),
        joinedload(Food.province),
        selectinload(Food.images),
    ).filter(
        Food.id != target_food.id,
        or_(Food.category_id == target_food.category_id, Food.province_id == target_food.province_id)
    ).limit(limit).all()

    result = []
    for f in related:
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
            is_favorite=False
        ))
    return result


@router.post("", response_model=FoodDetail, status_code=status.HTTP_201_CREATED)
def create_food(
    food_in: FoodCreate,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Tạo mới món ăn (Chỉ Admin)."""
    existing = db.query(Food).filter(
        or_(Food.slug == food_in.slug, Food.ai_class_label == food_in.ai_class_label)
    ).first()
    if existing:
        raise HTTPException(status_code=400, detail="Món ăn với slug hoặc nhãn AI này đã tồn tại.")

    food = Food(**food_in.model_dump())
    db.add(food)
    db.commit()
    db.refresh(food)

    # Add default image
    def_img = FoodImage(food_id=food.id, image_url=f"/uploads/foods/{food.slug}.jpg", caption=food.name, is_primary=True)
    db.add(def_img)
    db.commit()
    log_activity(db, admin, "CREATE", "food", food.id, f"Tạo món ăn '{food.name}'")

    return get_food_detail(id=food.id, db=db, current_user=admin)


@router.put("/{id}", response_model=FoodDetail)
def update_food(
    id: int,
    food_in: FoodUpdate,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Cập nhật thông tin món ăn (Chỉ Admin)."""
    food = db.query(Food).options(
        joinedload(Food.category),
        joinedload(Food.province),
        selectinload(Food.images),
        selectinload(Food.food_ingredients).joinedload(FoodIngredient.ingredient),
    ).filter(Food.id == id).first()
    if not food:
        raise HTTPException(status_code=404, detail="Không tìm thấy món ăn.")

    update_data = food_in.model_dump(exclude_unset=True)
    for field, value in update_data.items():
        setattr(food, field, value)

    db.commit()
    db.refresh(food)
    log_activity(db, admin, "UPDATE", "food", food.id, f"Cập nhật món ăn '{food.name}'")
    return get_food_detail(id=food.id, db=db, current_user=admin)


@router.delete("/{id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_food(
    id: int,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Xóa món ăn (Chỉ Admin)."""
    food = db.query(Food).options(
        joinedload(Food.category),
        joinedload(Food.province),
        selectinload(Food.images),
        selectinload(Food.food_ingredients).joinedload(FoodIngredient.ingredient),
    ).filter(Food.id == id).first()
    if not food:
        raise HTTPException(status_code=404, detail="Không tìm thấy món ăn.")

    food_name = food.name
    db.query(FoodEmbedding).filter(FoodEmbedding.food_id == id).delete()
    db.delete(food)
    db.commit()
    invalidate_embeddings_cache()
    log_activity(db, admin, "DELETE", "food", id, f"Xóa món ăn '{food_name}'")
    return None
