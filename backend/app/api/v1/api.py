"""
MEKONG FOOD AI - API Router V1
Aggregates all sub-routers: Auth, Foods, Categories, Provinces, Recognition, Favorites, Users, Admin, Feedbacks.
"""

from fastapi import APIRouter
from app.api.v1.endpoints import (
    auth, foods, categories, provinces, recognition, favorites, users, admin, feedbacks, notifications
)

api_router = APIRouter()

api_router.include_router(auth.router, prefix="/auth", tags=["1. Xác thực & Người dùng (Authentication)"])
api_router.include_router(foods.router, prefix="/foods", tags=["2. Món ăn & Khám phá (Foods)"])
api_router.include_router(categories.router, prefix="/categories", tags=["3. Danh mục ẩm thực (Categories)"])
api_router.include_router(provinces.router, prefix="/provinces", tags=["4. Tỉnh thành ĐBSCL (Provinces)"])
api_router.include_router(recognition.router, prefix="/recognition", tags=["5. Nhận dạng AI (AI Computer Vision)"])
api_router.include_router(favorites.router, prefix="/favorites", tags=["6. Yêu thích (Favorites)"])
api_router.include_router(users.router, prefix="/users", tags=["7. Quản lý tài khoản (Users)"])
api_router.include_router(notifications.router, prefix="/notifications", tags=["8. Thông báo hệ thống (Notifications)"])
api_router.include_router(admin.router, prefix="/admin", tags=["9. Quản trị & Thống kê (Admin)"])
api_router.include_router(feedbacks.router, prefix="/feedbacks", tags=["10. Phản hồi & Góp ý (Feedbacks)"])
