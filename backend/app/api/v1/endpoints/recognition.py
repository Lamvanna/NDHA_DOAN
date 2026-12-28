"""
MEKONG FOOD AI - Food Recognition API (Deep Learning Computer Vision Core)
POST /api/recognition/predict
GET  /api/recognition/history
GET  /api/recognition/{id}
"""

import os
import uuid
from typing import List, Optional
from PIL import Image
from fastapi import APIRouter, Depends, HTTPException, UploadFile, File, Form, status
from starlette.concurrency import run_in_threadpool
from sqlalchemy.orm import Session, joinedload, selectinload
from sqlalchemy import desc
from app.db.session import get_db
from app.core.config import settings
from app.core.rate_limit import predict_limiter
from app.models.models import Food, RecognitionHistory, RecognitionResult, User
from app.schemas.schemas import RecognitionResponse, RecognitionHistoryItem, TopPrediction, FoodDetail
from app.services.ai_inference import classifier_service
from app.services.embedding_store import get_dynamic_embeddings
from app.api.deps import get_current_user_optional, get_current_user
from app.api.v1.endpoints.foods import get_food_detail

router = APIRouter()


def _primary_food_image_url(food: Optional[Food]) -> Optional[str]:
    if not food:
        return None
    prim = next((im.image_url for im in food.images if im.is_primary), None)
    return prim or (food.images[0].image_url if food.images else f"/uploads/foods/{food.slug}.jpg")


@router.post("/predict", response_model=RecognitionResponse, dependencies=[Depends(predict_limiter)])
async def predict_food(
    image: UploadFile = File(..., description="Tập tin hình ảnh món ăn (JPG/PNG)"),
    db: Session = Depends(get_db),
    current_user: Optional[User] = Depends(get_current_user_optional)
):
    """
    Nhận dạng món ăn miền Tây & Khmer qua ảnh sử dụng Computer Vision (MobileNetV3).
    Thực hiện: Tiền xử lý -> Inference PyTorch -> Tính Top-3 xác suất -> Lưu lịch sử -> Trả về thông tin văn hóa ẩm thực.
    """
    # 1. Validate file format (fallback to .jpg if mobile camera filename lacks extension)
    allowed_extensions = {".jpg", ".jpeg", ".png", ".webp"}
    raw_name = image.filename or "capture.jpg"
    file_ext = os.path.splitext(raw_name)[1].lower() or ".jpg"
    if file_ext not in allowed_extensions:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Định dạng tập tin không được hỗ trợ. Vui lòng tải lên ảnh JPG, PNG hoặc WebP."
        )

    # 2. Enforce max upload size (10 MB)
    max_bytes = settings.MAX_UPLOAD_MB * 1024 * 1024
    content = await image.read()
    if len(content) > max_bytes:
        raise HTTPException(
            status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
            detail=f"Kích thước ảnh vượt quá giới hạn cho phép ({settings.MAX_UPLOAD_MB} MB)."
        )

    # 3. Save uploaded image to uploads/recognition/ and verify with Pillow before inference
    unique_filename = f"recog_{uuid.uuid4().hex[:12]}_{int(uuid.uuid1().time)}{file_ext}"
    saved_filepath = os.path.join(settings.RECOGNITION_UPLOADS_DIR, unique_filename)

    with open(saved_filepath, "wb") as buffer:
        buffer.write(content)

    try:
        with Image.open(saved_filepath) as img:
            img.verify()
    except Exception:
        if os.path.exists(saved_filepath):
            os.remove(saved_filepath)
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Tập tin tải lên không phải hình ảnh hợp lệ hoặc đã bị hỏng."
        )

    relative_url = f"/uploads/recognition/{unique_filename}"

    # 4. Real AI Computer Vision Inference (trained 25 classes + dynamic food embeddings)
    dynamic_embeddings = get_dynamic_embeddings(db)
    pred_result = await run_in_threadpool(
        classifier_service.predict,
        saved_filepath,
        settings.AI_CONFIDENCE_THRESHOLD,
        dynamic_embeddings,
    )

    status_str = pred_result["status"]
    confidence = pred_result["confidence_score"]
    inference_ms = pred_result["inference_time_ms"]
    top_preds_raw = pred_result["top_predictions"]

    # 4. Enrich Top-3 predictions with database food records (single batched query)
    enriched_top_preds: List[TopPrediction] = []
    matched_food_detail = None
    best_food_id = None
    best_label = top_preds_raw[0]["class_label"] if top_preds_raw else "unknown"

    pred_labels = [p["class_label"] for p in top_preds_raw]
    matched_foods = (
        db.query(Food)
        .options(joinedload(Food.province), selectinload(Food.images))
        .filter(Food.ai_class_label.in_(pred_labels))
        .all()
        if pred_labels
        else []
    )
    food_by_label = {f.ai_class_label: f for f in matched_foods}

    for p in top_preds_raw:
        food_record = food_by_label.get(p["class_label"])
        food_id = food_record.id if food_record else None

        img_url = _primary_food_image_url(food_record)

        enriched_top_preds.append(TopPrediction(
            rank=p["rank"],
            food_id=food_id,
            class_label=p["class_label"],
            class_name_vn=food_record.name if food_record else p["class_name_vn"],
            name_khmer=food_record.khmer_name if food_record else p["name_khmer"],
            probability=p["probability"],
            percentage=p["percentage"],
            short_description=food_record.short_description if food_record else None,
            province_name=food_record.province.name if (food_record and food_record.province) else p["province_name"],
            image_url=img_url
        ))

    # If successfully identified above threshold, load full food details & increment count
    if status_str == "SUCCESS" and enriched_top_preds:
        top_match = enriched_top_preds[0]
        if top_match.food_id:
            best_food_id = top_match.food_id
            food_entity = db.query(Food).filter(Food.id == best_food_id).first()
            if food_entity:
                food_entity.recognition_count += 1
                db.commit()
                matched_food_detail = get_food_detail(id=best_food_id, db=db, current_user=current_user)

    # 5. Save record to recognition_history table
    history_entry = RecognitionHistory(
        user_id=current_user.id if current_user else None,
        input_image_path=relative_url,
        predicted_food_id=best_food_id,
        predicted_label=best_label,
        confidence_score=confidence,
        model_version=pred_result["model_version"],
        status=status_str,
        inference_time_ms=inference_ms
    )
    db.add(history_entry)
    db.commit()
    db.refresh(history_entry)

    # Save Top-K results
    for ep in enriched_top_preds:
        rec_result = RecognitionResult(
            history_id=history_entry.id,
            rank=ep.rank,
            food_id=ep.food_id,
            class_label=ep.class_label,
            class_name_vn=ep.class_name_vn,
            probability=ep.probability
        )
        db.add(rec_result)
    db.commit()

    return RecognitionResponse(
        status=status_str,
        confidence_score=confidence,
        percentage=pred_result["percentage"],
        inference_time_ms=inference_ms,
        model_version=pred_result["model_version"],
        input_image_url=relative_url,
        predicted_food=matched_food_detail,
        top_predictions=enriched_top_preds,
        message=pred_result["message"]
    )


@router.get("/history", response_model=List[RecognitionHistoryItem])
def get_recognition_history(
    skip: int = 0,
    limit: int = 20,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Lấy danh sách lịch sử nhận dạng của người dùng."""
    records = db.query(RecognitionHistory).filter(
        RecognitionHistory.user_id == current_user.id
    ).order_by(desc(RecognitionHistory.created_at)).offset(skip).limit(limit).all()

    items = []
    for r in records:
        vn_name = r.predicted_food.name if r.predicted_food else r.predicted_label
        items.append(RecognitionHistoryItem(
            id=r.id,
            input_image_url=r.input_image_path,
            predicted_label=r.predicted_label,
            class_name_vn=vn_name,
            confidence_score=r.confidence_score,
            percentage=f"{r.confidence_score * 100.0:.1f}%",
            status=r.status,
            created_at=r.created_at,
            food_id=r.predicted_food_id
        ))
    return items


@router.get("/{id}", response_model=RecognitionResponse)
def get_recognition_item(
    id: int,
    db: Session = Depends(get_db),
    current_user: Optional[User] = Depends(get_current_user_optional)
):
    """Chi tiết một lượt nhận dạng trong quá khứ."""
    r = db.query(RecognitionHistory).filter(RecognitionHistory.id == id).first()
    if not r:
        raise HTTPException(status_code=404, detail="Không tìm thấy bản ghi nhận dạng.")

    # Fetch results with eager-loaded food/province/images
    results = (
        db.query(RecognitionResult)
        .options(
            joinedload(RecognitionResult.food).joinedload(Food.province),
            joinedload(RecognitionResult.food).selectinload(Food.images),
        )
        .filter(RecognitionResult.history_id == r.id)
        .order_by(RecognitionResult.rank.asc())
        .all()
    )

    enriched_top = []
    for res in results:
        food = res.food
        enriched_top.append(TopPrediction(
            rank=res.rank,
            food_id=res.food_id,
            class_label=res.class_label,
            class_name_vn=res.class_name_vn,
            name_khmer=food.khmer_name if food else None,
            probability=res.probability,
            percentage=f"{res.probability * 100.0:.1f}%",
            short_description=food.short_description if food else None,
            province_name=food.province.name if (food and food.province) else None,
            image_url=_primary_food_image_url(food)
        ))

    matched_detail = None
    if r.predicted_food_id:
        matched_detail = get_food_detail(id=r.predicted_food_id, db=db, current_user=current_user)

    return RecognitionResponse(
        status=r.status,
        confidence_score=r.confidence_score,
        percentage=f"{r.confidence_score * 100.0:.1f}%",
        inference_time_ms=r.inference_time_ms if r.inference_time_ms is not None else 0.0,
        model_version=r.model_version,
        input_image_url=r.input_image_path,
        predicted_food=matched_detail,
        top_predictions=enriched_top,
        message="Chi tiết kết quả nhận dạng từ hệ thống."
    )


@router.delete("/history/{id}")
def delete_recognition_history_item(
    id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Xóa một mục khỏi lịch sử nhận dạng của người dùng."""
    item = db.query(RecognitionHistory).filter(
        RecognitionHistory.id == id,
        RecognitionHistory.user_id == current_user.id
    ).first()
    if not item:
        raise HTTPException(status_code=404, detail="Không tìm thấy bản ghi nhận dạng.")

    # Delete associated results
    db.query(RecognitionResult).filter(RecognitionResult.history_id == id).delete()
    db.delete(item)
    db.commit()
    return {"message": "Đã xóa bản ghi nhận dạng thành công.", "id": id}


@router.delete("/history")
def clear_recognition_history(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Xóa toàn bộ lịch sử nhận dạng của người dùng."""
    history_ids = [
        h.id for h in db.query(RecognitionHistory.id).filter(
            RecognitionHistory.user_id == current_user.id
        ).all()
    ]
    if history_ids:
        db.query(RecognitionResult).filter(RecognitionResult.history_id.in_(history_ids)).delete(synchronize_session=False)
        db.query(RecognitionHistory).filter(RecognitionHistory.user_id == current_user.id).delete(synchronize_session=False)
        db.commit()

    return {"message": "Đã xóa toàn bộ lịch sử nhận dạng."}
