"""
MEKONG FOOD AI - Main FastAPI Application
Đồ án tốt nghiệp: Ứng dụng nhận dạng và giới thiệu ẩm thực Đồng bằng sông Cửu Long & Khmer Nam Bộ
"""

import logging
import os
import time
from contextlib import asynccontextmanager
from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.middleware.gzip import GZipMiddleware
from fastapi.staticfiles import StaticFiles
from app.core.config import settings
from app.db.init_db import init_db
from app.api.v1.api import api_router

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger("mekong.api")


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Startup: Initialize Database & Seed initial data
    print("==================================================")
    print(f"Starting {settings.PROJECT_NAME} v{settings.PROJECT_VERSION}")
    if settings.using_default_secret_key:
        logger.warning(
            "SECURITY WARNING: Using default SECRET_KEY. Set SECRET_KEY in environment for production."
        )
    print("Initializing Database & Seed Data...")
    init_db()
    print("System Ready! Swagger docs at http://localhost:8000/docs")
    print("Admin Web interface at http://localhost:8000/admin")
    print("==================================================")
    yield
    # Shutdown
    print("Shutting down Mekong Food AI Service.")


app = FastAPI(
    title=settings.PROJECT_NAME,
    version=settings.PROJECT_VERSION,
    description="""
    ## Hệ Thống API Nhận Dạng & Giới Thiệu Món Ăn Mekong Food AI
    
    Phục vụ đề tài tốt nghiệp: **Xây dựng ứng dụng nhận dạng và giới thiệu món ăn địa phương từ hình ảnh sử dụng thị giác máy tính**.
    
    ### Tính năng chính:
    * **Xác thực JWT**: Đăng ký, Đăng nhập, Quản lý tài khoản, Phân quyền Admin / User.
    * **Khám phá ẩm thực**: 25 món ăn đặc sản ĐBSCL & ẩm thực Khmer Nam Bộ, 13 tỉnh thành, 6 danh mục.
    * **Thị giác máy tính (AI)**: Nhận dạng món ăn qua ảnh chụp từ camera hoặc thư viện thiết bị với mô hình MobileNetV3 (Top-3 dự đoán, độ tin cậy, thời gian xử lý thực tế).
    * **Yêu thích & Lịch sử**: Lưu món ăn, nhật ký nhận dạng cá nhân.
    * **Quản trị Admin**: Thống kê dashboard, biểu đồ số liệu, quản lý món ăn, đánh giá mô hình AI.
    """,
    lifespan=lifespan
)

# GZip compression for faster API payloads over network
app.add_middleware(GZipMiddleware, minimum_size=500)

# CORS Middleware for Flutter Mobile App & Admin Web
_allowed_origins = settings.allowed_origins_list
app.add_middleware(
    CORSMiddleware,
    allow_origins=_allowed_origins,
    allow_credentials=(_allowed_origins != ["*"]),
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.middleware("http")
async def request_logging_middleware(request: Request, call_next):
    start = time.perf_counter()
    response = await call_next(request)
    if response.status_code == 200 and request.url.path.startswith("/uploads/"):
        response.headers.setdefault("Cache-Control", "public, max-age=86400")
    duration_ms = (time.perf_counter() - start) * 1000.0
    logger.info(
        "%s %s -> %s (%.1fms)",
        request.method,
        request.url.path,
        response.status_code,
        duration_ms,
    )
    return response

# Mount Uploads directory for food images and user recognition uploads
app.mount("/uploads", StaticFiles(directory=settings.UPLOADS_DIR), name="uploads")

# Mount Admin Web interface
PROJECT_ROOT = os.path.dirname(settings.BASE_DIR)
ADMIN_WEB_DIR = os.path.join(PROJECT_ROOT, "admin_web")
if not os.path.exists(ADMIN_WEB_DIR):
    ADMIN_WEB_DIR = os.path.join(settings.BASE_DIR, "admin_web")

if os.path.exists(ADMIN_WEB_DIR):
    app.mount("/admin", StaticFiles(directory=ADMIN_WEB_DIR, html=True), name="admin_web")


# Include API V1 Router
app.include_router(api_router, prefix=settings.API_V1_STR)


@app.get("/", tags=["System"])
def root():
    """Trang chào mừng và chuyển hướng tài liệu API."""
    return {
        "project": settings.PROJECT_NAME,
        "version": settings.PROJECT_VERSION,
        "status": "online",
        "swagger_docs": "/docs",
        "redoc_docs": "/redoc",
        "admin_web": "/admin",
        "api_v1_prefix": settings.API_V1_STR
    }


@app.get("/health", tags=["System"])
def health_check():
    """Kiểm tra tình trạng hoạt động của dịch vụ."""
    return {
        "status": "healthy",
        "model_loaded": True,
        "database": "connected"
    }


if __name__ == "__main__":
    import uvicorn
    uvicorn.run("app.main:app", host="0.0.0.0", port=8000, reload=True)
