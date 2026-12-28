"""
MEKONG FOOD AI - Pydantic Data Validation Schemas
"""

from typing import List, Optional
from datetime import datetime
from pydantic import BaseModel, EmailStr


# ================= AUTH SCHEMAS =================
class UserRegister(BaseModel):
    full_name: str
    email: EmailStr
    password: str
    phone: Optional[str] = None


class UserLogin(BaseModel):
    email: EmailStr
    password: str


class ForgotPasswordRequest(BaseModel):
    email: EmailStr


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user_id: int
    full_name: str
    email: str
    role: str
    avatar_url: Optional[str] = None


class UserProfile(BaseModel):
    id: int
    full_name: str
    email: str
    avatar_url: Optional[str] = None
    phone: Optional[str] = None
    role: str
    created_at: datetime

    class Config:
        from_attributes = True


class UserUpdate(BaseModel):
    full_name: Optional[str] = None
    phone: Optional[str] = None
    avatar_url: Optional[str] = None


# ================= CATEGORY & PROVINCE SCHEMAS =================
class CategoryBase(BaseModel):
    name: str
    slug: str
    icon: Optional[str] = None
    description: Optional[str] = None


class CategoryResponse(CategoryBase):
    id: int
    foods_count: Optional[int] = 0

    class Config:
        from_attributes = True


class ProvinceResponse(BaseModel):
    id: int
    name: str
    slug: str
    region: str
    specialty_overview: Optional[str] = None
    foods_count: Optional[int] = 0

    class Config:
        from_attributes = True


# ================= INGREDIENT SCHEMAS =================
class IngredientResponse(BaseModel):
    id: int
    name: str
    type: Optional[str] = None
    description: Optional[str] = None
    quantity: Optional[str] = None
    is_key_ingredient: Optional[bool] = False

    class Config:
        from_attributes = True


# ================= FOOD SCHEMAS =================
class FoodImageResponse(BaseModel):
    id: int
    image_url: str
    caption: Optional[str] = None
    is_primary: bool

    class Config:
        from_attributes = True


class FoodBase(BaseModel):
    name: str
    khmer_name: Optional[str] = None
    slug: str
    ai_class_label: str
    short_description: str
    description: str
    flavor_profile: Optional[str] = None
    cooking_guide: Optional[str] = None
    origin_history: Optional[str] = None
    cultural_significance: Optional[str] = None
    price_range: Optional[str] = None
    serving_style: Optional[str] = None
    is_khmer_specialty: bool = False
    is_featured: bool = False
    category_id: int
    province_id: Optional[int] = None


class FoodCreate(FoodBase):
    pass


class FoodUpdate(BaseModel):
    name: Optional[str] = None
    khmer_name: Optional[str] = None
    short_description: Optional[str] = None
    description: Optional[str] = None
    flavor_profile: Optional[str] = None
    cooking_guide: Optional[str] = None
    origin_history: Optional[str] = None
    cultural_significance: Optional[str] = None
    price_range: Optional[str] = None
    serving_style: Optional[str] = None
    is_khmer_specialty: Optional[bool] = None
    is_featured: Optional[bool] = None
    category_id: Optional[int] = None
    province_id: Optional[int] = None


class FoodListItem(BaseModel):
    id: int
    name: str
    khmer_name: Optional[str] = None
    slug: str
    ai_class_label: str
    short_description: str
    price_range: Optional[str] = None
    is_khmer_specialty: bool
    is_featured: bool
    view_count: int
    recognition_count: int
    category_id: Optional[int] = None
    category_name: Optional[str] = None
    province_id: Optional[int] = None
    province_name: Optional[str] = None
    primary_image: Optional[str] = None
    is_favorite: Optional[bool] = False

    class Config:
        from_attributes = True


class FoodDetail(BaseModel):
    id: int
    name: str
    khmer_name: Optional[str] = None
    slug: str
    ai_class_label: str
    short_description: str
    description: str
    flavor_profile: Optional[str] = None
    cooking_guide: Optional[str] = None
    origin_history: Optional[str] = None
    cultural_significance: Optional[str] = None
    price_range: Optional[str] = None
    serving_style: Optional[str] = None
    is_khmer_specialty: bool
    is_featured: bool
    view_count: int
    recognition_count: int
    category_id: int
    category_name: Optional[str] = None
    province_id: Optional[int] = None
    province_name: Optional[str] = None
    primary_image: Optional[str] = None
    images: List[FoodImageResponse] = []
    ingredients: List[IngredientResponse] = []
    is_favorite: Optional[bool] = False

    class Config:
        from_attributes = True


# ================= RECOGNITION SCHEMAS =================
class TopPrediction(BaseModel):
    rank: int
    food_id: Optional[int] = None
    class_label: str
    class_name_vn: str
    name_khmer: Optional[str] = None
    probability: float
    percentage: str
    short_description: Optional[str] = None
    province_name: Optional[str] = None
    image_url: Optional[str] = None


class RecognitionResponse(BaseModel):
    status: str # SUCCESS, LOW_CONFIDENCE, INVALID_IMAGE
    confidence_score: float
    percentage: str
    inference_time_ms: float
    model_version: str
    input_image_url: str
    predicted_food: Optional[FoodDetail] = None
    top_predictions: List[TopPrediction] = []
    message: str


class RecognitionHistoryItem(BaseModel):
    id: int
    input_image_url: str
    predicted_label: str
    class_name_vn: str
    confidence_score: float
    percentage: str
    status: str
    created_at: datetime
    food_id: Optional[int] = None

    class Config:
        from_attributes = True


# ================= FAVORITE & FEEDBACK SCHEMAS =================
class FavoriteToggleResponse(BaseModel):
    food_id: int
    is_favorite: bool
    message: str


class FeedbackCreate(BaseModel):
    food_id: Optional[int] = None
    rating: Optional[int] = 5
    comment: str
    contact_email: Optional[str] = None


class FeedbackResponse(BaseModel):
    id: int
    food_id: Optional[int] = None
    food_name: Optional[str] = None
    rating: Optional[int] = None
    comment: str
    contact_email: Optional[str] = None
    status: str
    created_at: datetime

    class Config:
        from_attributes = True


# ================= ADMIN DASHBOARD SCHEMAS =================
class AdminDashboardStats(BaseModel):
    total_foods: int
    total_users: int
    total_recognitions: int
    successful_recognitions: int
    success_rate_percentage: float
    top_recognized_foods: List[dict]
    recognitions_by_date: List[dict]
    foods_by_category: List[dict]
    foods_by_province: List[dict]
    total_views: int = 0
    new_users_7d: int = 0
    active_users: int = 0
    low_confidence_recognitions: int = 0
    avg_inference_ms: float = 0.0
    total_favorites: int = 0
    pending_feedbacks: int = 0
    users_by_date: List[dict] = []
    recognitions_by_month: List[dict] = []
    recent_activity: List[dict] = []


class AIModelItem(BaseModel):
    id: int
    model_name: str
    architecture: str
    version: str
    accuracy_top1: float
    accuracy_top3: float
    f1_score: float
    is_active: bool
    parameters_count: Optional[int] = None
    size_mb: Optional[float] = None
    trained_epochs: Optional[int] = None
    created_at: datetime

    class Config:
        from_attributes = True
