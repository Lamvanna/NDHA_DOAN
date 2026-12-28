"""
MEKONG FOOD AI - Backend Configuration
Handles environment variables, security tokens, and file upload locations.
"""

import os
import time
from typing import List
from pydantic import BaseModel

# Process start time (used for uptime in /api/admin/system-info)
APP_STARTED_AT: float = time.time()

# Insecure development fallback; a warning is logged at startup when it is in use.
DEFAULT_SECRET_KEY = "mekong_food_ai_super_secret_jwt_key_2026_thesis"


def _load_dotenv_file() -> None:
    """Load key=value pairs from backend/.env into environment if not already set."""
    backend_dir = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    env_path = os.path.join(backend_dir, ".env")
    if not os.path.exists(env_path):
        return
    with open(env_path, "r", encoding="utf-8") as f:
        for raw_line in f:
            line = raw_line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, value = line.split("=", 1)
            os.environ.setdefault(key.strip(), value.strip().strip('"').strip("'"))


_load_dotenv_file()


class Settings(BaseModel):
    PROJECT_NAME: str = "Mekong Food AI"
    PROJECT_VERSION: str = "1.0.0"
    API_V1_STR: str = "/api"
    
    # Security
    SECRET_KEY: str = os.getenv("SECRET_KEY", DEFAULT_SECRET_KEY)
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60 * 24 * 7 # 7 days
    
    # Database: Default PostgreSQL, fallback to local SQLite for instant standalone run
    POSTGRES_SERVER: str = os.getenv("POSTGRES_SERVER", "localhost")
    POSTGRES_USER: str = os.getenv("POSTGRES_USER", "postgres")
    POSTGRES_PASSWORD: str = os.getenv("POSTGRES_PASSWORD", "postgres")
    POSTGRES_DB: str = os.getenv("POSTGRES_DB", "mekong_food_ai")
    POSTGRES_PORT: str = os.getenv("POSTGRES_PORT", "5432")
    
    DATABASE_URL: str = os.getenv(
        "DATABASE_URL", 
        f"postgresql://{POSTGRES_USER}:{POSTGRES_PASSWORD}@{POSTGRES_SERVER}:{POSTGRES_PORT}/{POSTGRES_DB}"
    )
      
    # Fallback SQLite DB path
    SQLITE_URL: str = "sqlite:///./mekong_food.db"
    
    # AI Model
    MODEL_WEIGHTS_PATH: str = os.getenv(
        "MODEL_WEIGHTS_PATH",
        os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))), "ai_training", "weights", "mobilenetv3_mekong.pt")
    )
    AI_CONFIDENCE_THRESHOLD: float = 0.35  # mutable at runtime via PUT /api/admin/system-config

    # Upload limits
    MAX_UPLOAD_MB: int = 10

    # CORS: comma-separated origins, "*" = allow all (credentials disabled in that case)
    ALLOWED_ORIGINS: str = os.getenv("ALLOWED_ORIGINS", "*")

    # Rate limiting: trust X-Forwarded-For (rightmost hop) when behind a reverse proxy such as Render
    TRUST_PROXY_HEADERS: bool = os.getenv("TRUST_PROXY_HEADERS", "true").strip().lower() in ("1", "true", "yes")
    
    # File storage
    BASE_DIR: str = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    UPLOADS_DIR: str = os.path.join(BASE_DIR, "uploads")
    FOOD_UPLOADS_DIR: str = os.path.join(UPLOADS_DIR, "foods")
    RECOGNITION_UPLOADS_DIR: str = os.path.join(UPLOADS_DIR, "recognition")

    @property
    def allowed_origins_list(self) -> List[str]:
        items = [o.strip() for o in (self.ALLOWED_ORIGINS or "*").split(",") if o.strip()]
        return items or ["*"]

    @property
    def using_default_secret_key(self) -> bool:
        return self.SECRET_KEY == DEFAULT_SECRET_KEY


settings = Settings()

os.makedirs(settings.FOOD_UPLOADS_DIR, exist_ok=True)
os.makedirs(settings.RECOGNITION_UPLOADS_DIR, exist_ok=True)
