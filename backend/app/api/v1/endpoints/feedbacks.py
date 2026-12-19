"""
MEKONG FOOD AI - Feedbacks Endpoints
POST /api/feedbacks
GET  /api/feedbacks (Admin)
"""

from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from sqlalchemy import desc
from app.db.session import get_db
from app.models.models import Feedback, User, Food
from app.schemas.schemas import FeedbackCreate, FeedbackResponse
from app.api.deps import get_current_user_optional, get_current_admin

router = APIRouter()


@router.post("", response_model=FeedbackResponse, status_code=status.HTTP_201_CREATED)
def submit_feedback(
    fb_in: FeedbackCreate,
    db: Session = Depends(get_db),
    current_user: Optional[User] = Depends(get_current_user_optional)
):
    """Gửi phản hồi hoặc đánh giá món ăn / ứng dụng."""
    feedback = Feedback(
        user_id=current_user.id if current_user else None,
        food_id=fb_in.food_id,
        rating=fb_in.rating,
        comment=fb_in.comment,
        contact_email=fb_in.contact_email or (current_user.email if current_user else None),
        status="PENDING"
    )
    db.add(feedback)
    db.commit()
    db.refresh(feedback)

    food_name = feedback.food.name if feedback.food else None
    return FeedbackResponse(
        id=feedback.id,
        food_id=feedback.food_id,
        food_name=food_name,
        rating=feedback.rating,
        comment=feedback.comment,
        contact_email=feedback.contact_email,
        status=feedback.status,
        created_at=feedback.created_at
    )


@router.get("", response_model=List[FeedbackResponse])
def get_all_feedbacks(
    skip: int = 0,
    limit: int = 50,
    db: Session = Depends(get_db),
    admin: User = Depends(get_current_admin)
):
    """Danh sách phản hồi của người dùng (Admin)."""
    feedbacks = db.query(Feedback).order_by(desc(Feedback.created_at)).offset(skip).limit(limit).all()
    result = []
    for fb in feedbacks:
        result.append(FeedbackResponse(
            id=fb.id,
            food_id=fb.food_id,
            food_name=fb.food.name if fb.food else None,
            rating=fb.rating,
            comment=fb.comment,
            contact_email=fb.contact_email,
            status=fb.status,
            created_at=fb.created_at
        ))
    return result
