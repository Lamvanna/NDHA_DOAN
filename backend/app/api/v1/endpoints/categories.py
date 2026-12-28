"""
MEKONG FOOD AI - Categories Endpoints
GET  /api/categories
POST /api/categories (Admin)
"""

from typing import List
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import func, or_
from sqlalchemy.orm import Session
from app.db.session import get_db
from app.models.models import Category, Food, User
from app.schemas.schemas import CategoryResponse, CategoryBase
from app.api.deps import get_current_admin
from app.services.activity_log import log_activity

router = APIRouter()


@router.get("", response_model=List[CategoryResponse])
def get_categories(db: Session = Depends(get_db)):
    """Lấy danh sách tất cả danh mục ẩm thực kèm số lượng món ăn."""
    categories = db.query(Category).all()
    counts = dict(
        db.query(Food.category_id, func.count(Food.id))
        .group_by(Food.category_id)
        .all()
    )
    khmer_count = (
        db.query(func.count(Food.id))
        .filter(or_(Food.category_id == 3, Food.is_khmer_specialty == True))
        .scalar()
        or 0
    )
    result = []
    for c in categories:
        count = khmer_count if c.id == 3 else counts.get(c.id, 0)
        result.append(CategoryResponse(
            id=c.id,
            name=c.name,
            slug=c.slug,
            icon=c.icon,
            description=c.description,
            foods_count=count
        ))
    return result


@router.post("", response_model=CategoryResponse, status_code=status.HTTP_201_CREATED)
def create_category(
    cat_in: CategoryBase,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Tạo mới danh mục (Admin)."""
    existing = db.query(Category).filter(Category.slug == cat_in.slug).first()
    if existing:
        raise HTTPException(status_code=400, detail="Danh mục với slug này đã tồn tại.")

    cat = Category(**cat_in.model_dump())
    db.add(cat)
    db.commit()
    db.refresh(cat)
    log_activity(db, admin, "CREATE", "category", cat.id, f"Tạo danh mục '{cat.name}'")
    return CategoryResponse(
        id=cat.id,
        name=cat.name,
        slug=cat.slug,
        icon=cat.icon,
        description=cat.description,
        foods_count=0
    )


@router.put("/{id}", response_model=CategoryResponse)
def update_category(
    id: int,
    cat_in: CategoryBase,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Cập nhật danh mục ẩm thực (Admin)."""
    cat = db.query(Category).filter(Category.id == id).first()
    if not cat:
        raise HTTPException(status_code=404, detail="Không tìm thấy danh mục.")

    duplicate = db.query(Category).filter(
        Category.id != id,
        or_(Category.slug == cat_in.slug, Category.name == cat_in.name)
    ).first()
    if duplicate:
        raise HTTPException(status_code=400, detail="Tên hoặc slug danh mục đã tồn tại.")

    cat.name = cat_in.name
    cat.slug = cat_in.slug
    cat.icon = cat_in.icon
    cat.description = cat_in.description
    db.commit()
    db.refresh(cat)
    log_activity(db, admin, "UPDATE", "category", cat.id, f"Cập nhật danh mục '{cat.name}'")

    foods_count = db.query(func.count(Food.id)).filter(Food.category_id == cat.id).scalar() or 0
    return CategoryResponse(
        id=cat.id,
        name=cat.name,
        slug=cat.slug,
        icon=cat.icon,
        description=cat.description,
        foods_count=foods_count,
    )


@router.delete("/{id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_category(
    id: int,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Xóa danh mục rỗng chưa có món ăn (Admin)."""
    cat = db.query(Category).filter(Category.id == id).first()
    if not cat:
        raise HTTPException(status_code=404, detail="Không tìm thấy danh mục.")

    foods_count = db.query(func.count(Food.id)).filter(Food.category_id == id).scalar() or 0
    if foods_count > 0:
        raise HTTPException(
            status_code=400,
            detail=f"Không thể xóa danh mục '{cat.name}' vì vẫn còn {foods_count} món ăn."
        )

    cat_name = cat.name
    db.delete(cat)
    db.commit()
    log_activity(db, admin, "DELETE", "category", id, f"Xóa danh mục '{cat_name}'")
    return None
