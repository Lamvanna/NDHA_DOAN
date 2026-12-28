"""
MEKONG FOOD AI - SQLAlchemy Database Models
Includes 14 relational tables: Role, User, Category, Province, Food, FoodImage,
Ingredient, FoodIngredient, RecognitionHistory, RecognitionResult, Favorite, Notification, Feedback, AIModel,
plus ActivityLog (admin audit trail).
"""

from datetime import datetime
from sqlalchemy import Column, Integer, String, Boolean, Text, Float, DateTime, ForeignKey, Table
from sqlalchemy.orm import relationship
from app.db.base import Base


class Role(Base):
    __tablename__ = "roles"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(50), unique=True, nullable=False)
    description = Column(String(255), nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)

    users = relationship("User", back_populates="role")


class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    full_name = Column(String(150), nullable=False)
    email = Column(String(150), unique=True, index=True, nullable=False)
    hashed_password = Column(String(255), nullable=False)
    avatar_url = Column(String(500), nullable=True)
    phone = Column(String(20), nullable=True)
    is_active = Column(Boolean, default=True)
    role_id = Column(Integer, ForeignKey("roles.id"), nullable=False, default=2)
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

    role = relationship("Role", back_populates="users")
    favorites = relationship("Favorite", back_populates="user", cascade="all, delete-orphan")
    recognition_histories = relationship("RecognitionHistory", back_populates="user")
    notifications = relationship("Notification", back_populates="user", cascade="all, delete-orphan")
    feedbacks = relationship("Feedback", back_populates="user")


class Category(Base):
    __tablename__ = "categories"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(100), unique=True, nullable=False)
    slug = Column(String(120), unique=True, nullable=False)
    icon = Column(String(100), nullable=True)
    description = Column(Text, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)

    foods = relationship("Food", back_populates="category", cascade="all, delete-orphan")


class Province(Base):
    __tablename__ = "provinces"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(100), unique=True, nullable=False)
    slug = Column(String(120), unique=True, nullable=False)
    region = Column(String(100), default="Đồng bằng sông Cửu Long")
    specialty_overview = Column(Text, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)

    foods = relationship("Food", back_populates="province")


class Food(Base):
    __tablename__ = "foods"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(200), nullable=False)
    khmer_name = Column(String(200), nullable=True)
    slug = Column(String(220), unique=True, nullable=False)
    ai_class_label = Column(String(100), unique=True, nullable=False, index=True)
    short_description = Column(Text, nullable=False)
    description = Column(Text, nullable=False)
    flavor_profile = Column(String(255), nullable=True)
    cooking_guide = Column(Text, nullable=True)
    origin_history = Column(Text, nullable=True)
    cultural_significance = Column(Text, nullable=True)
    price_range = Column(String(100), nullable=True)
    serving_style = Column(String(255), nullable=True)
    is_khmer_specialty = Column(Boolean, default=False)
    is_featured = Column(Boolean, default=False)
    view_count = Column(Integer, default=0)
    recognition_count = Column(Integer, default=0)
    category_id = Column(Integer, ForeignKey("categories.id"), nullable=False)
    province_id = Column(Integer, ForeignKey("provinces.id"), nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

    category = relationship("Category", back_populates="foods")
    province = relationship("Province", back_populates="foods")
    images = relationship("FoodImage", back_populates="food", cascade="all, delete-orphan")
    food_ingredients = relationship("FoodIngredient", back_populates="food", cascade="all, delete-orphan")
    favorites = relationship("Favorite", back_populates="food", cascade="all, delete-orphan")


class FoodImage(Base):
    __tablename__ = "food_images"

    id = Column(Integer, primary_key=True, index=True)
    food_id = Column(Integer, ForeignKey("foods.id"), nullable=False)
    image_url = Column(String(500), nullable=False)
    caption = Column(String(255), nullable=True)
    is_primary = Column(Boolean, default=False)
    created_at = Column(DateTime, default=datetime.utcnow)

    food = relationship("Food", back_populates="images")


class Ingredient(Base):
    __tablename__ = "ingredients"

    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(150), unique=True, nullable=False)
    type = Column(String(100), nullable=True)
    description = Column(Text, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)

    food_ingredients = relationship("FoodIngredient", back_populates="ingredient", cascade="all, delete-orphan")


class FoodIngredient(Base):
    __tablename__ = "food_ingredients"

    food_id = Column(Integer, ForeignKey("foods.id"), primary_key=True)
    ingredient_id = Column(Integer, ForeignKey("ingredients.id"), primary_key=True)
    quantity = Column(String(100), nullable=True)
    is_key_ingredient = Column(Boolean, default=False)

    food = relationship("Food", back_populates="food_ingredients")
    ingredient = relationship("Ingredient", back_populates="food_ingredients")


class RecognitionHistory(Base):
    __tablename__ = "recognition_history"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=True, index=True)
    input_image_path = Column(String(500), nullable=False)
    predicted_food_id = Column(Integer, ForeignKey("foods.id"), nullable=True)
    predicted_label = Column(String(100), nullable=False)
    confidence_score = Column(Float, nullable=False)
    model_version = Column(String(50), default="MobileNetV3-Mekong-v1.0")
    status = Column(String(50), default="SUCCESS") # SUCCESS, LOW_CONFIDENCE, INVALID_IMAGE
    inference_time_ms = Column(Float, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)

    user = relationship("User", back_populates="recognition_histories")
    predicted_food = relationship("Food")
    results = relationship("RecognitionResult", back_populates="history", cascade="all, delete-orphan")


class RecognitionResult(Base):
    __tablename__ = "recognition_results"

    id = Column(Integer, primary_key=True, index=True)
    history_id = Column(Integer, ForeignKey("recognition_history.id"), nullable=False)
    rank = Column(Integer, nullable=False) # 1, 2, 3
    food_id = Column(Integer, ForeignKey("foods.id"), nullable=True)
    class_label = Column(String(100), nullable=False)
    class_name_vn = Column(String(200), nullable=False)
    probability = Column(Float, nullable=False)

    history = relationship("RecognitionHistory", back_populates="results")
    food = relationship("Food")


class Favorite(Base):
    __tablename__ = "favorites"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False, index=True)
    food_id = Column(Integer, ForeignKey("foods.id"), nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)

    user = relationship("User", back_populates="favorites")
    food = relationship("Food", back_populates="favorites")


class Notification(Base):
    __tablename__ = "notifications"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    title = Column(String(200), nullable=False)
    message = Column(Text, nullable=False)
    type = Column(String(50), default="INFO")
    is_read = Column(Boolean, default=False)
    created_at = Column(DateTime, default=datetime.utcnow)

    user = relationship("User", back_populates="notifications")


class Feedback(Base):
    __tablename__ = "feedbacks"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=True)
    food_id = Column(Integer, ForeignKey("foods.id"), nullable=True)
    rating = Column(Integer, nullable=True)
    comment = Column(Text, nullable=False)
    contact_email = Column(String(150), nullable=True)
    status = Column(String(50), default="PENDING")
    created_at = Column(DateTime, default=datetime.utcnow)

    user = relationship("User", back_populates="feedbacks")
    food = relationship("Food")


class AIModel(Base):
    __tablename__ = "ai_models"

    id = Column(Integer, primary_key=True, index=True)
    model_name = Column(String(100), nullable=False)
    architecture = Column(String(100), nullable=False)
    version = Column(String(50), unique=True, nullable=False)
    accuracy_top1 = Column(Float, nullable=False)
    accuracy_top3 = Column(Float, nullable=False)
    f1_score = Column(Float, nullable=False)
    file_path = Column(String(500), nullable=False)
    is_active = Column(Boolean, default=False)
    parameters_count = Column(Integer, nullable=True)
    size_mb = Column(Float, nullable=True)
    trained_epochs = Column(Integer, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)


class FoodEmbedding(Base):
    __tablename__ = "food_embeddings"

    id = Column(Integer, primary_key=True, index=True)
    food_id = Column(Integer, ForeignKey("foods.id", ondelete="CASCADE"), nullable=False, index=True)
    food_image_id = Column(Integer, ForeignKey("food_images.id", ondelete="CASCADE"), nullable=True, index=True)
    embedding_json = Column(Text, nullable=False)
    model_version = Column(String(50), default="MobileNetV3-Mekong-v1.0")
    created_at = Column(DateTime, default=datetime.utcnow)

    food = relationship("Food")
    food_image = relationship("FoodImage")


class ActivityLog(Base):
    """Nhật ký thao tác của quản trị viên (bảng mới, tạo qua create_all)."""
    __tablename__ = "activity_logs"

    id = Column(Integer, primary_key=True, index=True)
    admin_id = Column(Integer, ForeignKey("users.id", ondelete="SET NULL"), nullable=True, index=True)
    action = Column(String(30), nullable=False, index=True)  # CREATE/UPDATE/DELETE/TOGGLE/ACTIVATE/BROADCAST/CONFIG
    entity = Column(String(50), nullable=False)
    entity_id = Column(Integer, nullable=True)
    description = Column(Text, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, index=True)

    admin = relationship("User")
