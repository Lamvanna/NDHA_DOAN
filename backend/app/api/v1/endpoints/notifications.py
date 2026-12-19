"""
MEKONG FOOD AI - Notifications Management Endpoints
GET    /api/notifications
PUT    /api/notifications/{id}/read
PUT    /api/notifications/read-all
DELETE /api/notifications/{id}
"""

from typing import List, Optional
from datetime import datetime
from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, ConfigDict
from sqlalchemy.orm import Session
from sqlalchemy import desc
from app.db.session import get_db
from app.models.models import Notification, User
from app.api.deps import get_current_user

router = APIRouter()


class NotificationResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    title: str
    message: str
    type: str
    is_read: bool
    created_at: datetime


@router.get("", response_model=List[NotificationResponse])
def get_notifications(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Lấy danh sách thông báo của người dùng."""
    notifs = db.query(Notification).filter(
        Notification.user_id == current_user.id
    ).order_by(desc(Notification.created_at)).all()

    # If no notifications exist, create welcoming initial notifications
    if not notifs:
        sample_notifs = [
            Notification(
                user_id=current_user.id,
                title="Chào mừng bạn đến với Mekong Food AI!",
                message="Ứng dụng nhận diện và khám phá văn hóa ẩm thực Đồng bằng sông Cửu Long & Khmer Nam Bộ.",
                type="WELCOME",
                is_read=False,
                created_at=datetime.utcnow()
            ),
            Notification(
                user_id=current_user.id,
                title="Tính năng mới: AI Nhận Dạng 25 Món Đặc Sản",
                message="Chụp ảnh món ăn ngay hôm nay để trải nghiệm mô hình MobileNetV3 với độ chính xác cao.",
                type="FEATURE",
                is_read=False,
                created_at=datetime.utcnow()
            ),
            Notification(
                user_id=current_user.id,
                title="Khám phá đặc sản Khmer Nam Bộ",
                message="Khám phá hương vị cốm dẹp Ombok, bún nước lèo và bánh cống Sóc Trăng trứ danh.",
                type="DISCOVERY",
                is_read=True,
                created_at=datetime.utcnow()
            ),
        ]
        db.add_all(sample_notifs)
        db.commit()
        notifs = sample_notifs

    return notifs


@router.put("/{id}/read")
def mark_as_read(
    id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Đánh dấu một thông báo là đã đọc."""
    notif = db.query(Notification).filter(
        Notification.id == id,
        Notification.user_id == current_user.id
    ).first()
    if not notif:
        raise HTTPException(status_code=404, detail="Không tìm thấy thông báo.")

    notif.is_read = True
    db.commit()
    return {"message": "Đã đánh dấu thông báo là đã đọc.", "id": id}


@router.put("/read-all")
def mark_all_as_read(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Đánh dấu tất cả thông báo là đã đọc."""
    db.query(Notification).filter(
        Notification.user_id == current_user.id,
        Notification.is_read == False
    ).update({"is_read": True})
    db.commit()
    return {"message": "Tất cả thông báo đã được đánh dấu là đã đọc."}


@router.delete("/{id}")
def delete_notification(
    id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Xóa một thông báo."""
    notif = db.query(Notification).filter(
        Notification.id == id,
        Notification.user_id == current_user.id
    ).first()
    if not notif:
        raise HTTPException(status_code=404, detail="Không tìm thấy thông báo.")

    db.delete(notif)
    db.commit()
    return {"message": "Đã xóa thông báo thành công.", "id": id}
