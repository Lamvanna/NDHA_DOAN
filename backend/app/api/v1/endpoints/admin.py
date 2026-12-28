"""
MEKONG FOOD AI - Admin Management & Analytics Endpoints
GET  /api/admin/dashboard
GET  /api/admin/users
PUT  /api/admin/users/{id}/toggle-status
GET  /api/admin/ai-models
POST /api/admin/ai-models/{id}/activate
GET  /api/admin/recognitions
"""

import os
import platform
import shutil
import time
import uuid
from datetime import datetime, timedelta
from typing import List, Literal, Optional
from fastapi import APIRouter, Depends, File, Form, HTTPException, Query, UploadFile, status
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session, joinedload, selectinload
from sqlalchemy import case, func, desc, or_
from app.core.config import APP_STARTED_AT, settings
from app.db.session import engine, get_db
from app.models.models import (
    ActivityLog, User, Role, Food, Category, Province, FoodImage, FoodEmbedding, Ingredient, FoodIngredient,
    RecognitionHistory, RecognitionResult, AIModel, Feedback, Favorite, Notification
)
from app.schemas.schemas import AdminDashboardStats, AIModelItem
from app.api.deps import get_current_admin
from app.services.activity_log import log_activity
from app.services.ai_inference import classifier_service
from app.services.embedding_store import index_food_image_embedding, invalidate_embeddings_cache

router = APIRouter()


def _fmt_dt(dt: Optional[datetime]) -> str:
    return dt.strftime("%Y-%m-%d %H:%M:%S") if dt else ""


def _build_user_detail(db: Session, user: User) -> dict:
    rec_count = db.query(func.count(RecognitionHistory.id)).filter(RecognitionHistory.user_id == user.id).scalar() or 0
    fav_count = db.query(func.count(Favorite.id)).filter(Favorite.user_id == user.id).scalar() or 0
    fb_count = db.query(func.count(Feedback.id)).filter(Feedback.user_id == user.id).scalar() or 0
    recent_recs = (
        db.query(RecognitionHistory)
        .options(joinedload(RecognitionHistory.predicted_food))
        .filter(RecognitionHistory.user_id == user.id)
        .order_by(desc(RecognitionHistory.created_at))
        .limit(10)
        .all()
    )
    return {
        "id": user.id,
        "full_name": user.full_name,
        "email": user.email,
        "phone": user.phone,
        "avatar_url": user.avatar_url,
        "role": user.role.name if user.role else "user",
        "is_active": user.is_active,
        "created_at": _fmt_dt(user.created_at),
        "updated_at": _fmt_dt(user.updated_at),
        "recognitions_count": rec_count,
        "favorites_count": fav_count,
        "feedbacks_count": fb_count,
        "recent_recognitions": [
            {
                "id": r.id,
                "predicted_food": r.predicted_food.name if r.predicted_food else r.predicted_label,
                "confidence_score": f"{r.confidence_score * 100:.1f}%",
                "status": r.status,
                "created_at": _fmt_dt(r.created_at),
            }
            for r in recent_recs
        ],
    }


_DASHBOARD_CACHE: dict = {"ts": 0.0, "data": None}
_DASHBOARD_TTL_SECONDS = 15.0


@router.get("/dashboard", response_model=AdminDashboardStats)
def get_dashboard_stats(
    refresh: bool = Query(False, description="Bỏ qua cache ngắn hạn để lấy số liệu mới nhất"),
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """
    Thống kê tổng hợp cho Dashboard Quản Trị (phục vụ biểu đồ Chart.js):
    Toàn bộ số liệu đều lấy trực tiếp từ cơ sở dữ liệu (0 khi chưa có dữ liệu).
    Tối ưu gom truy vấn SQL + cache ngắn 15s giảm độ trễ mạng Neon PostgreSQL.
    """
    now_mono = time.monotonic()
    if not refresh and _DASHBOARD_CACHE["data"] is not None and (now_mono - _DASHBOARD_CACHE["ts"]) < _DASHBOARD_TTL_SECONDS:
        return _DASHBOARD_CACHE["data"]

    seven_days_ago = datetime.utcnow() - timedelta(days=7)
    today = datetime.utcnow().date()
    seven_day_start = datetime.combine(today - timedelta(days=6), datetime.min.time())

    total_foods, total_views = db.query(
        func.count(Food.id),
        func.coalesce(func.sum(Food.view_count), 0),
    ).one()
    total_foods = int(total_foods or 0)
    total_views = int(total_views or 0)

    total_users, active_users, new_users_7d = db.query(
        func.count(User.id),
        func.coalesce(func.sum(case((User.is_active == True, 1), else_=0)), 0),
        func.coalesce(func.sum(case((User.created_at >= seven_days_ago, 1), else_=0)), 0),
    ).one()
    total_users = int(total_users or 0)
    active_users = int(active_users or 0)
    new_users_7d = int(new_users_7d or 0)

    total_recog, success_recog, low_conf_recog, avg_inf = db.query(
        func.count(RecognitionHistory.id),
        func.coalesce(func.sum(case((RecognitionHistory.status == "SUCCESS", 1), else_=0)), 0),
        func.coalesce(func.sum(case((RecognitionHistory.status == "LOW_CONFIDENCE", 1), else_=0)), 0),
        func.avg(RecognitionHistory.inference_time_ms),
    ).one()
    total_recog = int(total_recog or 0)
    success_recog = int(success_recog or 0)
    low_conf_recog = int(low_conf_recog or 0)
    rate = (success_recog / total_recog * 100.0) if total_recog > 0 else 0.0
    avg_inference_ms = round(float(avg_inf or 0.0), 1)

    total_favorites = int(db.query(func.count(Favorite.id)).scalar() or 0)
    pending_feedbacks = int(
        db.query(func.count(Feedback.id)).filter(Feedback.status == "PENDING").scalar() or 0
    )

    # Top 6 recognized foods
    top_foods = db.query(
        Food.id, Food.name, Food.ai_class_label, Food.recognition_count, Food.view_count
    ).order_by(desc(Food.recognition_count)).limit(6).all()

    top_foods_list = [
        {"id": f[0], "name": f[1], "label": f[2], "recognition_count": f[3], "view_count": f[4]}
        for f in top_foods
    ]

    # Activity & new users over last 7 days via 2 GROUP BY queries (replaces 14 queries)
    rec_day_rows = (
        db.query(func.date(RecognitionHistory.created_at), func.count(RecognitionHistory.id))
        .filter(RecognitionHistory.created_at >= seven_day_start)
        .group_by(func.date(RecognitionHistory.created_at))
        .all()
    )
    rec_by_day = {str(d): int(c) for d, c in rec_day_rows if d is not None}

    usr_day_rows = (
        db.query(func.date(User.created_at), func.count(User.id))
        .filter(User.created_at >= seven_day_start)
        .group_by(func.date(User.created_at))
        .all()
    )
    usr_by_day = {str(d): int(c) for d, c in usr_day_rows if d is not None}

    activity_by_date = []
    users_by_date = []
    for i in range(6, -1, -1):
        day = today - timedelta(days=i)
        day_key = day.isoformat()
        day_str = day.strftime("%d/%m")
        activity_by_date.append({"date": day_str, "count": rec_by_day.get(day_key, 0)})
        users_by_date.append({"date": day_str, "count": usr_by_day.get(day_key, 0)})

    # Recognitions by month (last 6 months, oldest -> newest)
    month_keys = []
    for i in range(5, -1, -1):
        m = today.month - i
        y = today.year
        while m <= 0:
            m += 12
            y -= 1
        month_keys.append((y, m))

    first_y, first_m = month_keys[0]
    month_start = datetime(first_y, first_m, 1)
    rec_dates = db.query(RecognitionHistory.created_at).filter(
        RecognitionHistory.created_at >= month_start
    ).all()
    month_counts = {k: 0 for k in month_keys}
    for (dt,) in rec_dates:
        if dt and (dt.year, dt.month) in month_counts:
            month_counts[(dt.year, dt.month)] += 1
    recognitions_by_month = [
        {"month": f"{m:02d}/{y}", "count": month_counts[(y, m)]}
        for (y, m) in month_keys
    ]

    # Foods by category & province via single JOIN + GROUP BY each
    cat_rows = (
        db.query(Category.name, func.count(Food.id))
        .outerjoin(Food, Food.category_id == Category.id)
        .group_by(Category.id, Category.name)
        .order_by(Category.id.asc())
        .all()
    )
    foods_by_cat = [{"category": name, "count": int(cnt)} for name, cnt in cat_rows]

    prov_rows = (
        db.query(Province.name, func.count(Food.id))
        .join(Food, Food.province_id == Province.id)
        .group_by(Province.id, Province.name)
        .order_by(Province.id.asc())
        .all()
    )
    foods_by_prov = [{"province": name, "count": int(cnt)} for name, cnt in prov_rows if cnt > 0]

    # Recent activity feed (max 10, newest first)
    feed_items = []
    for r in (
        db.query(RecognitionHistory)
        .options(joinedload(RecognitionHistory.predicted_food), joinedload(RecognitionHistory.user))
        .order_by(desc(RecognitionHistory.created_at))
        .limit(10)
        .all()
    ):
        if not r.created_at:
            continue
        food_name = r.predicted_food.name if r.predicted_food else r.predicted_label
        who = r.user.full_name if r.user else "Khách"
        feed_items.append((r.created_at, {
            "type": "recognition",
            "title": f"Nhận dạng: {food_name}",
            "subtitle": f"{who} • {r.confidence_score * 100:.1f}% ({r.status})",
            "created_at": _fmt_dt(r.created_at),
        }))

    for u in db.query(User).order_by(desc(User.created_at)).limit(10).all():
        if not u.created_at:
            continue
        feed_items.append((u.created_at, {
            "type": "user",
            "title": f"Người dùng mới: {u.full_name}",
            "subtitle": u.email,
            "created_at": _fmt_dt(u.created_at),
        }))

    for fb in db.query(Feedback).order_by(desc(Feedback.created_at)).limit(10).all():
        if not fb.created_at:
            continue
        feed_items.append((fb.created_at, {
            "type": "feedback",
            "title": f"Phản hồi ({fb.status})",
            "subtitle": (fb.comment or "")[:80],
            "created_at": _fmt_dt(fb.created_at),
        }))

    for al in (
        db.query(ActivityLog)
        .options(joinedload(ActivityLog.admin))
        .order_by(desc(ActivityLog.created_at))
        .limit(10)
        .all()
    ):
        if not al.created_at:
            continue
        adm_name = al.admin.full_name if al.admin else "Admin"
        feed_items.append((al.created_at, {
            "type": "admin",
            "title": f"{adm_name}: {al.action} {al.entity}",
            "subtitle": (al.description or "")[:80],
            "created_at": _fmt_dt(al.created_at),
        }))

    feed_items.sort(key=lambda x: x[0], reverse=True)
    recent_activity = [item for _, item in feed_items[:10]]

    result = AdminDashboardStats(
        total_foods=total_foods,
        total_users=total_users,
        total_recognitions=total_recog,
        successful_recognitions=success_recog,
        success_rate_percentage=round(rate, 1),
        top_recognized_foods=top_foods_list,
        recognitions_by_date=activity_by_date,
        foods_by_category=foods_by_cat,
        foods_by_province=foods_by_prov,
        total_views=total_views,
        new_users_7d=new_users_7d,
        active_users=active_users,
        low_confidence_recognitions=low_conf_recog,
        avg_inference_ms=avg_inference_ms,
        total_favorites=total_favorites,
        pending_feedbacks=pending_feedbacks,
        users_by_date=users_by_date,
        recognitions_by_month=recognitions_by_month,
        recent_activity=recent_activity,
    )
    _DASHBOARD_CACHE["ts"] = now_mono
    _DASHBOARD_CACHE["data"] = result
    return result


class UserAdminUpdatePayload(BaseModel):
    full_name: Optional[str] = None
    phone: Optional[str] = None
    role: Optional[Literal["admin", "user"]] = None
    is_active: Optional[bool] = None


@router.get("/users")
def get_users_list(
    q: Optional[str] = Query(None),
    role: Optional[str] = Query(None),
    status: Optional[str] = Query(None),
    skip: int = 0,
    limit: int = 50,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Danh sách người dùng hệ thống với tìm kiếm và lọc phía server."""
    query = db.query(User).options(joinedload(User.role))
    if q and q.strip():
        term = f"%{q.strip()}%"
        query = query.filter(
            or_(User.full_name.ilike(term), User.email.ilike(term), User.phone.ilike(term))
        )
    if role in ("admin", "user"):
        query = query.filter(User.role.has(Role.name == role))
    if status == "active":
        query = query.filter(User.is_active == True)
    elif status == "locked":
        query = query.filter(User.is_active == False)

    users = query.order_by(User.id.asc()).offset(skip).limit(limit).all()
    user_ids = [u.id for u in users]
    rec_counts = (
        dict(
            db.query(RecognitionHistory.user_id, func.count(RecognitionHistory.id))
            .filter(RecognitionHistory.user_id.in_(user_ids))
            .group_by(RecognitionHistory.user_id)
            .all()
        )
        if user_ids else {}
    )
    fav_counts = (
        dict(
            db.query(Favorite.user_id, func.count(Favorite.id))
            .filter(Favorite.user_id.in_(user_ids))
            .group_by(Favorite.user_id)
            .all()
        )
        if user_ids else {}
    )

    return [
        {
            "id": u.id,
            "full_name": u.full_name,
            "email": u.email,
            "phone": u.phone,
            "avatar_url": u.avatar_url,
            "role": u.role.name if u.role else "user",
            "is_active": u.is_active,
            "recognitions_count": rec_counts.get(u.id, 0),
            "favorites_count": fav_counts.get(u.id, 0),
            "created_at": _fmt_dt(u.created_at),
        }
        for u in users
    ]


@router.get("/users/{id}")
def get_user_detail(
    id: int,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Chi tiết người dùng kèm thống kê và lịch sử nhận dạng gần nhất."""
    user = db.query(User).options(joinedload(User.role)).filter(User.id == id).first()
    if not user:
        raise HTTPException(status_code=404, detail="Không tìm thấy người dùng.")
    return _build_user_detail(db, user)


@router.put("/users/{id}")
def update_user(
    id: int,
    payload: UserAdminUpdatePayload,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Cập nhật thông tin hoặc phân quyền người dùng (chống tự hạ quyền/tự khóa)."""
    user = db.query(User).options(joinedload(User.role)).filter(User.id == id).first()
    if not user:
        raise HTTPException(status_code=404, detail="Không tìm thấy người dùng.")

    if user.id == admin.id:
        if payload.is_active is False or (payload.role is not None and payload.role != "admin"):
            raise HTTPException(
                status_code=400,
                detail="Không thể tự hạ quyền hoặc tự khóa tài khoản quản trị hiện tại.",
            )

    if payload.full_name is not None:
        cleaned = payload.full_name.strip()
        if not cleaned:
            raise HTTPException(status_code=400, detail="Họ tên không được để trống.")
        user.full_name = cleaned
    if payload.phone is not None:
        user.phone = payload.phone.strip() or None
    if payload.role is not None:
        target_role = db.query(Role).filter(Role.name == payload.role).first()
        if not target_role:
            raise HTTPException(status_code=400, detail="Vai trò không hợp lệ.")
        user.role_id = target_role.id
    if payload.is_active is not None:
        user.is_active = payload.is_active

    db.commit()
    db.refresh(user)
    log_activity(db, admin, "UPDATE", "user", user.id, f"Cập nhật người dùng '{user.email}'")
    return _build_user_detail(db, user)


@router.put("/users/{id}/toggle-status")
def toggle_user_status(
    id: int,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Kích hoạt hoặc khóa tài khoản người dùng."""
    user = db.query(User).filter(User.id == id).first()
    if not user:
        raise HTTPException(status_code=404, detail="Không tìm thấy người dùng.")
    if user.id == admin.id:
        raise HTTPException(status_code=400, detail="Không thể tự khóa tài khoản quản trị hiện tại.")

    user.is_active = not user.is_active
    db.commit()
    state_label = "kích hoạt" if user.is_active else "khóa"
    log_activity(db, admin, "TOGGLE", "user", user.id, f"Đã {state_label} tài khoản '{user.email}'")
    return {"id": user.id, "is_active": user.is_active, "message": "Đã cập nhật trạng thái người dùng."}


@router.get("/ai-models", response_model=List[AIModelItem])
def get_ai_models(
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Danh sách các phiên bản mô hình AI (MobileNetV3, ResNet18, EfficientNetB0)."""
    models = db.query(AIModel).all()
    return models


@router.post("/ai-models/{id}/activate")
def activate_ai_model(
    id: int,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Chuyển đổi mô hình AI đang phục vụ nhận dạng."""
    model = db.query(AIModel).filter(AIModel.id == id).first()
    if not model:
        raise HTTPException(status_code=404, detail="Không tìm thấy mô hình AI.")

    # Deactivate others, activate target
    db.query(AIModel).update({AIModel.is_active: False})
    model.is_active = True
    db.commit()
    log_activity(db, admin, "ACTIVATE", "ai_model", model.id, f"Kích hoạt mô hình '{model.model_name}'")
    return {"message": f"Đã kích hoạt mô hình '{model.model_name}' ({model.architecture}) thành công."}


@router.get("/recognitions")
def get_all_recognitions(
    skip: int = 0,
    limit: int = 50,
    status_filter: Optional[str] = None,
    q: Optional[str] = None,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Nhật ký lịch sử nhận dạng toàn hệ thống."""
    query = db.query(RecognitionHistory).options(
        joinedload(RecognitionHistory.predicted_food),
        joinedload(RecognitionHistory.user),
        selectinload(RecognitionHistory.results),
    )
    if status_filter:
        query = query.filter(RecognitionHistory.status == status_filter)
    if q and q.strip():
        term = f"%{q.strip()}%"
        query = (
            query.outerjoin(Food, RecognitionHistory.predicted_food_id == Food.id)
            .outerjoin(User, RecognitionHistory.user_id == User.id)
            .filter(
                or_(
                    RecognitionHistory.predicted_label.ilike(term),
                    Food.name.ilike(term),
                    User.full_name.ilike(term),
                    User.email.ilike(term),
                )
            )
        )

    records = query.order_by(desc(RecognitionHistory.created_at)).offset(skip).limit(limit).all()
    result = []
    for r in records:
        food_name = r.predicted_food.name if r.predicted_food else r.predicted_label
        user_name = r.user.full_name if r.user else "Khách vãng lai"
        top_preds = [
            {
                "rank": res.rank,
                "name": res.class_name_vn,
                "percentage": f"{res.probability * 100:.1f}%",
            }
            for res in sorted(r.results, key=lambda x: x.rank)
        ]
        result.append({
            "id": r.id,
            "user_name": user_name,
            "predicted_food": food_name,
            "confidence_score": f"{r.confidence_score * 100:.1f}%",
            "confidence_value": round(float(r.confidence_score), 4),
            "model_version": r.model_version,
            "status": r.status,
            "latency_ms": f"{r.inference_time_ms:.1f}ms" if r.inference_time_ms is not None else "—",
            "inference_time_ms": r.inference_time_ms,
            "image_url": r.input_image_path,
            "top_predictions": top_preds,
            "created_at": _fmt_dt(r.created_at),
        })
    return result


@router.get("/recognitions/stats")
def get_recognition_stats(
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Thống kê tổng hợp lịch sử nhận dạng AI."""
    total = db.query(RecognitionHistory).count()
    success = db.query(RecognitionHistory).filter(RecognitionHistory.status == "SUCCESS").count()
    low_confidence = db.query(RecognitionHistory).filter(RecognitionHistory.status == "LOW_CONFIDENCE").count()
    invalid = db.query(RecognitionHistory).filter(RecognitionHistory.status == "INVALID_IMAGE").count()
    success_rate = round((success / total * 100.0) if total > 0 else 0.0, 1)

    avg_conf_raw = db.query(func.avg(RecognitionHistory.confidence_score)).scalar()
    avg_inf_raw = db.query(func.avg(RecognitionHistory.inference_time_ms)).filter(
        RecognitionHistory.inference_time_ms.isnot(None)
    ).scalar()

    by_status_rows = (
        db.query(RecognitionHistory.status, func.count(RecognitionHistory.id))
        .group_by(RecognitionHistory.status)
        .all()
    )
    top_label_rows = (
        db.query(RecognitionHistory.predicted_label, func.count(RecognitionHistory.id).label("cnt"))
        .group_by(RecognitionHistory.predicted_label)
        .order_by(desc("cnt"))
        .limit(8)
        .all()
    )
    labels = [lbl for lbl, _ in top_label_rows]
    food_map = (
        {f.ai_class_label: f.name for f in db.query(Food).filter(Food.ai_class_label.in_(labels)).all()}
        if labels else {}
    )

    return {
        "total": total,
        "success": success,
        "low_confidence": low_confidence,
        "invalid": invalid,
        "success_rate": success_rate,
        "avg_confidence": round(float(avg_conf_raw or 0.0), 4),
        "avg_inference_ms": round(float(avg_inf_raw or 0.0), 1),
        "by_status": [{"status": st, "count": cnt} for st, cnt in by_status_rows],
        "top_labels": [
            {"label": lbl, "food_name": food_map.get(lbl, lbl), "count": cnt}
            for lbl, cnt in top_label_rows
        ],
    }


@router.get("/ingredients")
def get_all_ingredients(
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Danh sách toàn bộ nguyên liệu kèm số món sử dụng."""
    ingredients = db.query(Ingredient).order_by(Ingredient.id.asc()).all()
    counts = dict(
        db.query(FoodIngredient.ingredient_id, func.count(FoodIngredient.food_id))
        .group_by(FoodIngredient.ingredient_id)
        .all()
    )
    return [
        {
            "id": ing.id,
            "name": ing.name,
            "type": ing.type or "Khác",
            "description": ing.description or "",
            "foods_count": counts.get(ing.id, 0),
        }
        for ing in ingredients
    ]


@router.get("/images")
def get_all_images(
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Thư viện toàn bộ hình ảnh món ăn và tỉnh thành trong hệ thống."""
    food_imgs = (
        db.query(FoodImage, Food.name, Food.slug)
        .join(Food, FoodImage.food_id == Food.id)
        .order_by(Food.id.asc(), FoodImage.is_primary.desc(), FoodImage.id.asc())
        .all()
    )
    provinces = db.query(Province).order_by(Province.id.asc()).all()

    items = [
        {
            "id": img.id,
            "group": "food",
            "title": food_name,
            "subtitle": img.caption or ("Ảnh đại diện chính" if img.is_primary else "Ảnh món ăn"),
            "image_url": img.image_url,
            "is_primary": img.is_primary,
        }
        for img, food_name, _ in food_imgs
    ]
    for p in provinces:
        items.append({
            "id": f"prov_{p.id}",
            "group": "province",
            "title": p.name,
            "subtitle": p.region or "Đồng bằng sông Cửu Long",
            "image_url": f"/uploads/provinces/{p.slug}.jpg",
            "is_primary": True,
        })
    return items


class IngredientPayload(BaseModel):
    name: str
    type: Optional[str] = "Khác"
    description: Optional[str] = None


class ProvinceUpdatePayload(BaseModel):
    name: Optional[str] = None
    region: Optional[str] = None
    specialty_overview: Optional[str] = None


class FeedbackStatusPayload(BaseModel):
    status: str


@router.put("/provinces/{id}")
def update_province(
    id: int,
    payload: ProvinceUpdatePayload,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Cập nhật thông tin tổng quan tỉnh thành."""
    prov = db.query(Province).filter(Province.id == id).first()
    if not prov:
        raise HTTPException(status_code=404, detail="Không tìm thấy tỉnh thành.")
    if payload.name is not None:
        prov.name = payload.name.strip()
    if payload.region is not None:
        prov.region = payload.region.strip()
    if payload.specialty_overview is not None:
        prov.specialty_overview = payload.specialty_overview.strip()
    db.commit()
    log_activity(db, admin, "UPDATE", "province", prov.id, f"Cập nhật tỉnh thành '{prov.name}'")
    return {"id": prov.id, "name": prov.name, "message": "Đã cập nhật thông tin tỉnh thành."}


@router.post("/ingredients", status_code=status.HTTP_201_CREATED)
def create_ingredient(
    payload: IngredientPayload,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Thêm nguyên liệu mới."""
    name = payload.name.strip()
    if db.query(Ingredient).filter(Ingredient.name == name).first():
        raise HTTPException(status_code=400, detail="Nguyên liệu này đã tồn tại.")
    ing = Ingredient(name=name, type=payload.type or "Khác", description=payload.description)
    db.add(ing)
    db.commit()
    db.refresh(ing)
    log_activity(db, admin, "CREATE", "ingredient", ing.id, f"Thêm nguyên liệu '{ing.name}'")
    return {"id": ing.id, "name": ing.name, "type": ing.type, "description": ing.description or "", "foods_count": 0}


@router.put("/ingredients/{id}")
def update_ingredient(
    id: int,
    payload: IngredientPayload,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Cập nhật thông tin nguyên liệu."""
    ing = db.query(Ingredient).filter(Ingredient.id == id).first()
    if not ing:
        raise HTTPException(status_code=404, detail="Không tìm thấy nguyên liệu.")
    name = payload.name.strip()
    dup = db.query(Ingredient).filter(Ingredient.id != id, Ingredient.name == name).first()
    if dup:
        raise HTTPException(status_code=400, detail="Tên nguyên liệu đã tồn tại.")
    ing.name = name
    ing.type = payload.type or "Khác"
    ing.description = payload.description
    db.commit()
    log_activity(db, admin, "UPDATE", "ingredient", ing.id, f"Cập nhật nguyên liệu '{ing.name}'")
    return {"id": ing.id, "name": ing.name, "message": "Đã cập nhật nguyên liệu."}


@router.delete("/ingredients/{id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_ingredient(
    id: int,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Xóa nguyên liệu."""
    ing = db.query(Ingredient).filter(Ingredient.id == id).first()
    if not ing:
        raise HTTPException(status_code=404, detail="Không tìm thấy nguyên liệu.")
    ing_name = ing.name
    db.delete(ing)
    db.commit()
    log_activity(db, admin, "DELETE", "ingredient", id, f"Xóa nguyên liệu '{ing_name}'")
    return None


@router.post("/foods/{food_id}/image", status_code=status.HTTP_201_CREATED)
async def upload_food_image(
    food_id: int,
    image: UploadFile = File(...),
    caption: Optional[str] = Form(None),
    is_primary: bool = Form(True),
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Tải lên ảnh thật cho món ăn và lưu vào thư viện ảnh."""
    food = db.query(Food).filter(Food.id == food_id).first()
    if not food:
        raise HTTPException(status_code=404, detail="Không tìm thấy món ăn.")

    allowed_ext = {".jpg", ".jpeg", ".png", ".webp"}
    ext = os.path.splitext(image.filename or "photo.jpg")[1].lower() or ".jpg"
    if ext not in allowed_ext:
        raise HTTPException(status_code=400, detail="Chỉ hỗ trợ ảnh JPG, PNG hoặc WebP.")

    os.makedirs(settings.FOOD_UPLOADS_DIR, exist_ok=True)
    filename = f"{food.slug}-{uuid.uuid4().hex[:6]}{ext}"
    filepath = os.path.join(settings.FOOD_UPLOADS_DIR, filename)
    with open(filepath, "wb") as buf:
        shutil.copyfileobj(image.file, buf)

    if is_primary:
        db.query(FoodImage).filter(FoodImage.food_id == food_id).update({FoodImage.is_primary: False})

    img_url = f"/uploads/foods/{filename}"
    new_img = FoodImage(
        food_id=food_id,
        image_url=img_url,
        caption=caption or food.name,
        is_primary=is_primary,
    )
    db.add(new_img)
    db.commit()
    db.refresh(new_img)
    indexed = index_food_image_embedding(db, food_id, new_img.id, filepath)
    log_activity(db, admin, "CREATE", "food_image", new_img.id, f"Tải ảnh cho món '{food.name}'")
    return {
        "id": new_img.id,
        "image_url": new_img.image_url,
        "is_primary": new_img.is_primary,
        "embedding_indexed": indexed,
    }


@router.delete("/images/{image_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_food_image(
    image_id: int,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Xóa ảnh món ăn khỏi thư viện."""
    img = db.query(FoodImage).filter(FoodImage.id == image_id).first()
    if not img:
        raise HTTPException(status_code=404, detail="Không tìm thấy hình ảnh.")
    db.query(FoodEmbedding).filter(FoodEmbedding.food_image_id == image_id).delete()
    db.delete(img)
    db.commit()
    invalidate_embeddings_cache()
    log_activity(db, admin, "DELETE", "food_image", image_id, f"Xóa ảnh món ăn #{image_id}")
    return None


@router.delete("/recognitions/{id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_recognition_log(
    id: int,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Xóa bản ghi nhật ký nhận dạng AI."""
    rec = db.query(RecognitionHistory).filter(RecognitionHistory.id == id).first()
    if not rec:
        raise HTTPException(status_code=404, detail="Không tìm thấy bản ghi nhận dạng.")
    db.query(RecognitionResult).filter(RecognitionResult.history_id == id).delete()
    db.delete(rec)
    db.commit()
    log_activity(db, admin, "DELETE", "recognition", id, f"Xóa bản ghi nhận dạng #{id}")
    return None


@router.put("/feedbacks/{id}/status")
def update_feedback_status(
    id: int,
    payload: FeedbackStatusPayload,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Cập nhật trạng thái xử lý phản hồi."""
    fb = db.query(Feedback).filter(Feedback.id == id).first()
    if not fb:
        raise HTTPException(status_code=404, detail="Không tìm thấy phản hồi.")
    fb.status = payload.status
    db.commit()
    log_activity(db, admin, "UPDATE", "feedback", fb.id, f"Cập nhật trạng thái phản hồi -> {fb.status}")
    return {"id": fb.id, "status": fb.status}


@router.delete("/feedbacks/{id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_feedback(
    id: int,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Xóa phản hồi."""
    fb = db.query(Feedback).filter(Feedback.id == id).first()
    if not fb:
        raise HTTPException(status_code=404, detail="Không tìm thấy phản hồi.")
    db.delete(fb)
    db.commit()
    log_activity(db, admin, "DELETE", "feedback", id, f"Xóa phản hồi #{id}")
    return None


class BroadcastNotificationPayload(BaseModel):
    title: str
    message: str
    type: Literal["INFO", "SYSTEM", "PROMO"] = "INFO"


class SystemConfigPayload(BaseModel):
    confidence_threshold: float = Field(..., ge=0.05, le=0.95)


@router.get("/activity-logs")
def get_activity_logs(
    action: Optional[str] = Query(None),
    skip: int = 0,
    limit: int = 50,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Nhật ký thao tác của quản trị viên."""
    query = db.query(ActivityLog).options(joinedload(ActivityLog.admin))
    if action and action.strip():
        query = query.filter(ActivityLog.action == action.strip().upper())
    logs = query.order_by(desc(ActivityLog.created_at), desc(ActivityLog.id)).offset(skip).limit(limit).all()
    return [
        {
            "id": lg.id,
            "admin_name": lg.admin.full_name if lg.admin else "Hệ thống",
            "action": lg.action,
            "entity": lg.entity,
            "entity_id": lg.entity_id,
            "description": lg.description or "",
            "created_at": _fmt_dt(lg.created_at),
        }
        for lg in logs
    ]


@router.post("/notifications/broadcast")
def broadcast_notification(
    payload: BroadcastNotificationPayload,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Gửi thông báo hàng loạt đến toàn bộ người dùng đang hoạt động."""
    title = payload.title.strip()
    message = payload.message.strip()
    if not title or not message:
        raise HTTPException(status_code=400, detail="Tiêu đề và nội dung thông báo không được để trống.")

    active_user_ids = [uid for (uid,) in db.query(User.id).filter(User.is_active == True).all()]
    notifications = [
        Notification(user_id=uid, title=title, message=message, type=payload.type)
        for uid in active_user_ids
    ]
    if notifications:
        db.add_all(notifications)
        db.commit()

    sent_count = len(notifications)
    log_activity(db, admin, "BROADCAST", "notification", None, f"Gửi '{title}' tới {sent_count} người dùng")
    return {"sent_count": sent_count}


@router.get("/system-info")
def get_system_info(
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Thông tin hệ thống và cấu hình AI runtime."""
    active_model = db.query(AIModel).filter(AIModel.is_active == True).first()
    model_version = active_model.version if active_model else "MobileNetV3-Mekong-v1.0"
    return {
        "project_name": settings.PROJECT_NAME,
        "version": settings.PROJECT_VERSION,
        "model_version": model_version,
        "model_loaded": classifier_service.model is not None,
        "weights_path_exists": os.path.exists(classifier_service.weights_path),
        "classes_count": len(classifier_service.class_names),
        "confidence_threshold": settings.AI_CONFIDENCE_THRESHOLD,
        "database_engine": engine.dialect.name,
        "uptime_seconds": round(time.time() - APP_STARTED_AT, 1),
        "python_version": platform.python_version(),
        "max_upload_mb": settings.MAX_UPLOAD_MB,
    }


@router.put("/system-config")
def update_system_config(
    payload: SystemConfigPayload,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Cập nhật cấu hình AI runtime (ngưỡng tin cậy 0.05–0.95)."""
    settings.AI_CONFIDENCE_THRESHOLD = round(float(payload.confidence_threshold), 4)
    log_activity(
        db, admin, "CONFIG", "system_config", None,
        f"Cập nhật ngưỡng tin cậy AI -> {settings.AI_CONFIDENCE_THRESHOLD}"
    )
    return get_system_info(db=db, admin=admin)
