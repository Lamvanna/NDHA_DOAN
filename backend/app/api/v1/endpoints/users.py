"""
MEKONG FOOD AI - User Profile Management Endpoints
GET /api/users/profile
PUT /api/users/profile
PUT /api/users/change-password
"""

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel
from sqlalchemy.orm import Session
from app.db.session import get_db
from app.models.models import User
from app.schemas.schemas import UserProfile, UserUpdate
from app.core.security import verify_password, get_password_hash
from app.api.deps import get_current_user

router = APIRouter()


class ChangePasswordRequest(BaseModel):
    current_password: str
    new_password: str


@router.get("/profile", response_model=UserProfile)
def get_profile(current_user: User = Depends(get_current_user)):
    """Lấy thông tin hồ sơ người dùng."""
    role_name = current_user.role.name if current_user.role else "user"
    return UserProfile(
        id=current_user.id,
        full_name=current_user.full_name,
        email=current_user.email,
        avatar_url=current_user.avatar_url,
        phone=current_user.phone,
        role=role_name,
        created_at=current_user.created_at
    )


@router.put("/profile", response_model=UserProfile)
def update_profile(
    user_in: UserUpdate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Cập nhật họ tên, số điện thoại, ảnh đại diện."""
    if user_in.full_name is not None:
        current_user.full_name = user_in.full_name
    if user_in.phone is not None:
        current_user.phone = user_in.phone
    if user_in.avatar_url is not None:
        current_user.avatar_url = user_in.avatar_url

    db.commit()
    db.refresh(current_user)
    role_name = current_user.role.name if current_user.role else "user"

    return UserProfile(
        id=current_user.id,
        full_name=current_user.full_name,
        email=current_user.email,
        avatar_url=current_user.avatar_url,
        phone=current_user.phone,
        role=role_name,
        created_at=current_user.created_at
    )


@router.put("/change-password")
def change_password(
    req: ChangePasswordRequest,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Đổi mật khẩu tài khoản."""
    if not verify_password(req.current_password, current_user.hashed_password):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Mật khẩu hiện tại không chính xác."
        )

    current_user.hashed_password = get_password_hash(req.new_password)
    db.commit()
    return {"message": "Đổi mật khẩu thành công."}
