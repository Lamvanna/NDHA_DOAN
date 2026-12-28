"""
MEKONG FOOD AI - Admin & Security Upgrade Tests
Tests Dashboard aggregates, Users CRUD/filtering, Recognitions stats & upload validation,
Activity logs, System info/config, and Rate limiting.
"""

import os
import sys
import uuid
import pytest
from fastapi.testclient import TestClient

BACKEND_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if BACKEND_DIR not in sys.path:
    sys.path.insert(0, BACKEND_DIR)

from app.main import app
from app.core.config import settings
from app.core.security import create_access_token
from app.core.rate_limit import ALL_LIMITERS
from app.db.session import SessionLocal
from app.models.models import ActivityLog, User


@pytest.fixture(scope="module")
def client():
    for limiter in ALL_LIMITERS:
        limiter.reset()
    with TestClient(app) as test_client:
        yield test_client


@pytest.fixture(scope="module")
def admin_ctx():
    db = SessionLocal()
    try:
        admin = db.query(User).filter(User.role_id == 1, User.is_active == True).first()
        assert admin is not None, "Expected at least one active admin user (role_id == 1)"
        token = create_access_token(subject=admin.id)
        return {"id": admin.id, "headers": {"Authorization": f"Bearer {token}"}}
    finally:
        db.close()


def _cleanup_activity_logs(since_id: int):
    db = SessionLocal()
    try:
        db.query(ActivityLog).filter(ActivityLog.id > since_id).delete(synchronize_session=False)
        db.commit()
    finally:
        db.close()


def _max_activity_log_id() -> int:
    db = SessionLocal()
    try:
        last = db.query(ActivityLog.id).order_by(ActivityLog.id.desc()).first()
        return last[0] if last else 0
    finally:
        db.close()


def test_admin_dashboard_real_fields(client, admin_ctx):
    res = client.get("/api/admin/dashboard", headers=admin_ctx["headers"])
    assert res.status_code == 200
    data = res.json()
    for key in (
        "total_foods", "total_users", "total_recognitions", "successful_recognitions",
        "success_rate_percentage", "top_recognized_foods", "recognitions_by_date",
        "foods_by_category", "foods_by_province",
        "total_views", "new_users_7d", "active_users", "low_confidence_recognitions",
        "avg_inference_ms", "total_favorites", "pending_feedbacks",
        "users_by_date", "recognitions_by_month", "recent_activity",
    ):
        assert key in data, f"Missing dashboard key: {key}"
    assert len(data["recognitions_by_date"]) == 7
    assert len(data["users_by_date"]) == 7
    assert len(data["recognitions_by_month"]) == 6
    assert len(data["recent_activity"]) <= 10


def test_admin_users_filter_detail_and_self_protection(client, admin_ctx):
    res = client.get("/api/admin/users?role=admin&status=active", headers=admin_ctx["headers"])
    assert res.status_code == 200
    admins = res.json()
    assert len(admins) >= 1
    first = admins[0]
    for key in ("id", "full_name", "email", "phone", "avatar_url", "role", "is_active", "recognitions_count", "favorites_count"):
        assert key in first

    # Detail
    detail_res = client.get(f"/api/admin/users/{admin_ctx['id']}", headers=admin_ctx["headers"])
    assert detail_res.status_code == 200
    detail = detail_res.json()
    assert detail["id"] == admin_ctx["id"]
    assert "recent_recognitions" in detail
    assert "feedbacks_count" in detail

    # Self-protection: cannot demote or lock self
    r1 = client.put(f"/api/admin/users/{admin_ctx['id']}", json={"role": "user"}, headers=admin_ctx["headers"])
    assert r1.status_code == 400
    r2 = client.put(f"/api/admin/users/{admin_ctx['id']}", json={"is_active": False}, headers=admin_ctx["headers"])
    assert r2.status_code == 400

    # Update a temporary user and clean up
    mark = _max_activity_log_id()
    email = f"admtest_{uuid.uuid4().hex[:8]}@mekongfood.ai"
    reg = client.post("/api/auth/register", json={
        "full_name": "Temp User",
        "email": email,
        "password": "TempUser@123",
    })
    assert reg.status_code == 201
    temp_uid = reg.json()["user_id"]
    try:
        upd = client.put(
            f"/api/admin/users/{temp_uid}",
            json={"full_name": "Temp User Updated", "phone": "0909123456"},
            headers=admin_ctx["headers"],
        )
        assert upd.status_code == 200
        assert upd.json()["full_name"] == "Temp User Updated"
        assert upd.json()["phone"] == "0909123456"
    finally:
        db = SessionLocal()
        try:
            u = db.query(User).filter(User.id == temp_uid).first()
            if u:
                db.delete(u)
                db.commit()
        finally:
            db.close()
        _cleanup_activity_logs(mark)


def test_admin_recognitions_and_stats(client, admin_ctx):
    res_stats = client.get("/api/admin/recognitions/stats", headers=admin_ctx["headers"])
    assert res_stats.status_code == 200
    stats = res_stats.json()
    for key in ("total", "success", "low_confidence", "invalid", "success_rate", "avg_confidence", "avg_inference_ms", "by_status", "top_labels"):
        assert key in stats

    res_list = client.get("/api/admin/recognitions?limit=10", headers=admin_ctx["headers"])
    assert res_list.status_code == 200
    items = res_list.json()
    if items:
        item = items[0]
        assert "confidence_value" in item
        assert "inference_time_ms" in item
        assert "top_predictions" in item


def test_recognition_upload_validation(client):
    # Invalid image bytes -> 400
    res_bad = client.post(
        "/api/recognition/predict",
        files={"image": ("corrupt.jpg", b"not-a-valid-jpeg-image", "image/jpeg")},
    )
    assert res_bad.status_code == 400

    # Oversized (> 10 MB) -> 413
    oversized = b"\xff\xd8\xff" + (b"0" * (10 * 1024 * 1024 + 64))
    res_big = client.post(
        "/api/recognition/predict",
        files={"image": ("huge.jpg", oversized, "image/jpeg")},
    )
    assert res_big.status_code == 413


def test_system_endpoints_and_activity_logs(client, admin_ctx):
    # Broadcast validation error (do NOT broadcast to all users)
    res_bcast = client.post(
        "/api/admin/notifications/broadcast",
        json={"title": "   ", "message": "Hello", "type": "INFO"},
        headers=admin_ctx["headers"],
    )
    assert res_bcast.status_code == 400

    # System info
    res_info = client.get("/api/admin/system-info", headers=admin_ctx["headers"])
    assert res_info.status_code == 200
    info = res_info.json()
    for key in (
        "project_name", "version", "model_version", "model_loaded", "weights_path_exists",
        "classes_count", "confidence_threshold", "database_engine", "uptime_seconds",
        "python_version", "max_upload_mb",
    ):
        assert key in info

    # System config (out-of-range -> 422, valid -> 200, restore original in finally)
    res_bad_cfg = client.put(
        "/api/admin/system-config",
        json={"confidence_threshold": 0.99},
        headers=admin_ctx["headers"],
    )
    assert res_bad_cfg.status_code == 422

    orig_threshold = settings.AI_CONFIDENCE_THRESHOLD
    mark = _max_activity_log_id()
    try:
        res_cfg = client.put(
            "/api/admin/system-config",
            json={"confidence_threshold": 0.42},
            headers=admin_ctx["headers"],
        )
        assert res_cfg.status_code == 200
        assert res_cfg.json()["confidence_threshold"] == 0.42

        # Activity logs should contain CONFIG
        res_logs = client.get("/api/admin/activity-logs?action=CONFIG&limit=5", headers=admin_ctx["headers"])
        assert res_logs.status_code == 200
        logs = res_logs.json()
        assert any(lg["action"] == "CONFIG" for lg in logs)
    finally:
        settings.AI_CONFIDENCE_THRESHOLD = orig_threshold
        _cleanup_activity_logs(mark)


def test_hybrid_dynamic_dish_embedding_recognition(client, admin_ctx):
    import io
    from PIL import Image, ImageDraw
    from app.models.models import Food, FoodEmbedding, FoodImage, RecognitionHistory, RecognitionResult, Category, Province

    db = SessionLocal()
    cat = db.query(Category).first()
    prov = db.query(Province).first()
    db.close()

    unique_label = f"__hybrid_dish_{os.getpid()}__"
    food_id = None
    uploaded_food_img_path = None
    recog_img_path = None
    mark = _max_activity_log_id()

    try:
        # 1. Create a brand new dish not in the 25 trained classes
        res_food = client.post(
            "/api/foods",
            headers=admin_ctx["headers"],
            json={
                "name": "Món Thử Nghiệm Hybrid",
                "slug": unique_label,
                "ai_class_label": unique_label,
                "short_description": "Món mới thêm qua Admin",
                "description": "Mô tả chi tiết món mới",
                "category_id": cat.id,
                "province_id": prov.id,
                "is_khmer_specialty": False,
                "is_featured": False,
            },
        )
        assert res_food.status_code == 201, res_food.text
        food_id = res_food.json()["id"]

        # 2. Upload a sample image for this new dish -> auto-indexes MobileNetV3 embedding
        sample_img = Image.new("RGB", (160, 160), (245, 215, 110))
        draw = ImageDraw.Draw(sample_img)
        draw.ellipse([25, 25, 135, 135], fill=(210, 80, 45))
        draw.rectangle([55, 55, 105, 105], fill=(40, 140, 70))
        buf_sample = io.BytesIO()
        sample_img.save(buf_sample, format="JPEG")
        buf_sample.seek(0)

        res_up = client.post(
            f"/api/admin/foods/{food_id}/image",
            headers=admin_ctx["headers"],
            files={"image": ("sample.jpg", buf_sample.getvalue(), "image/jpeg")},
            data={"caption": "Mẫu hybrid", "is_primary": "true"},
        )
        assert res_up.status_code == 201, res_up.text
        up_data = res_up.json()
        assert up_data["embedding_indexed"] is True
        uploaded_food_img_path = os.path.join(settings.FOOD_UPLOADS_DIR, os.path.basename(up_data["image_url"]))

        # 3. Query /api/recognition/predict with a slightly different image (crop/resize)
        query_img = sample_img.crop((8, 8, 152, 152)).resize((180, 180))
        buf_query = io.BytesIO()
        query_img.save(buf_query, format="JPEG")
        buf_query.seek(0)

        res_pred = client.post(
            "/api/recognition/predict",
            files={"image": ("query.jpg", buf_query.getvalue(), "image/jpeg")},
        )
        assert res_pred.status_code == 200, res_pred.text
        pred = res_pred.json()
        recog_img_path = os.path.join(settings.RECOGNITION_UPLOADS_DIR, os.path.basename(pred["input_image_url"]))

        assert pred["status"] == "SUCCESS"
        assert pred["top_predictions"][0]["class_label"] == unique_label
        assert pred["predicted_food"] is not None
        assert pred["predicted_food"]["id"] == food_id
    finally:
        db_clean = SessionLocal()
        try:
            if food_id:
                hist_ids = [
                    h.id for h in db_clean.query(RecognitionHistory.id).filter(
                        RecognitionHistory.predicted_food_id == food_id
                    ).all()
                ]
                if hist_ids:
                    db_clean.query(RecognitionResult).filter(RecognitionResult.history_id.in_(hist_ids)).delete(synchronize_session=False)
                    db_clean.query(RecognitionHistory).filter(RecognitionHistory.id.in_(hist_ids)).delete(synchronize_session=False)
                db_clean.query(FoodEmbedding).filter(FoodEmbedding.food_id == food_id).delete(synchronize_session=False)
                db_clean.query(FoodImage).filter(FoodImage.food_id == food_id).delete(synchronize_session=False)
                food_obj = db_clean.query(Food).filter(Food.id == food_id).first()
                if food_obj:
                    db_clean.delete(food_obj)
            db_clean.commit()
        finally:
            db_clean.close()

        for p in (uploaded_food_img_path, recog_img_path):
            if p and os.path.exists(p):
                os.remove(p)
        _cleanup_activity_logs(mark)
