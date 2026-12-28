"""
MEKONG FOOD AI - Authentication Endpoints
POST /api/auth/register
POST /api/auth/login
POST /api/auth/forgot-password
GET  /api/auth/me
"""

from datetime import timedelta
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from app.db.session import get_db
from app.core.security import verify_password, get_password_hash, create_access_token
from app.core.config import settings
from app.models.models import User, Role
from app.schemas.schemas import UserRegister, UserLogin, ForgotPasswordRequest, TokenResponse, UserProfile
from app.api.deps import get_current_user
from app.core.rate_limit import login_limiter, register_limiter

router = APIRouter()


@router.post(
    "/register",
    response_model=TokenResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(register_limiter)],
)
def register(user_in: UserRegister, db: Session = Depends(get_db)):
    """Đăng ký tài khoản người dùng mới."""
    existing_user = db.query(User).filter(User.email == user_in.email).first()
    if existing_user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Email này đã được sử dụng. Vui lòng chọn email khác hoặc đăng nhập."
        )

    # Default to user role (role_id = 2)
    user_role = db.query(Role).filter(Role.name == "user").first()
    role_id = user_role.id if user_role else 2

    user = User(
        full_name=user_in.full_name,
        email=user_in.email,
        hashed_password=get_password_hash(user_in.password),
        phone=user_in.phone,
        role_id=role_id,
        is_active=True
    )
    db.add(user)
    db.commit()
    db.refresh(user)

    access_token = create_access_token(subject=user.id)
    role_name = user.role.name if user.role else "user"

    return TokenResponse(
        access_token=access_token,
        token_type="bearer",
        user_id=user.id,
        full_name=user.full_name,
        email=user.email,
        role=role_name,
        avatar_url=user.avatar_url
    )


@router.post("/login", response_model=TokenResponse, dependencies=[Depends(login_limiter)])
def login(login_data: UserLogin, db: Session = Depends(get_db)):
    """Đăng nhập email và mật khẩu."""
    user = db.query(User).filter(User.email == login_data.email).first()
    if not user or not verify_password(login_data.password, user.hashed_password):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Email hoặc mật khẩu không chính xác."
        )

    if not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Tài khoản của bạn đã bị vô hiệu hóa."
        )

    access_token = create_access_token(subject=user.id)
    role_name = user.role.name if user.role else "user"

    return TokenResponse(
        access_token=access_token,
        token_type="bearer",
        user_id=user.id,
        full_name=user.full_name,
        email=user.email,
        role=role_name,
        avatar_url=user.avatar_url
    )


@router.post("/forgot-password")
def forgot_password(req: ForgotPasswordRequest, db: Session = Depends(get_db)):
    """Yêu cầu khôi phục mật khẩu qua email."""
    user = db.query(User).filter(User.email == req.email).first()
    if not user:
        # Avoid user enumeration in production, return success message
        return {"message": "Nếu email tồn tại trong hệ thống, hướng dẫn đặt lại mật khẩu đã được gửi đến hộp thư của bạn."}

    # In production, send real email with token. For demo/thesis, return test OTP
    return {
        "message": "Hướng dẫn đặt lại mật khẩu đã được gửi đến email của bạn.",
        "otp_hint": "123456" # For thesis review demonstration
    }


@router.get("/me", response_model=UserProfile)
def get_me(current_user: User = Depends(get_current_user)):
    """Lấy thông tin tài khoản đang đăng nhập."""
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
