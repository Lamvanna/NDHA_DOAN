"""
MEKONG FOOD AI - Database Session Factory
Connects to PostgreSQL by default; falls back gracefully to SQLite if PostgreSQL is unavailable.
"""

import os
from sqlalchemy import create_engine
from sqlalchemy.engine.url import make_url
from sqlalchemy.orm import sessionmaker
from app.core.config import settings


# Test PostgreSQL connection; if fails, fall back to SQLite
def get_engine():
    try:
        db_uri = settings.DATABASE_URL
        if db_uri.startswith("postgres://"):
            db_uri = db_uri.replace("postgres://", "postgresql+psycopg2://", 1)
        elif db_uri.startswith("postgresql://"):
            db_uri = db_uri.replace("postgresql://", "postgresql+psycopg2://", 1)

        is_pg = "postgresql" in db_uri
        pg_engine = create_engine(
            db_uri,
            pool_pre_ping=True,
            pool_recycle=300,
            connect_args={"connect_timeout": 15} if is_pg else {},
        )
        with pg_engine.connect() as conn:
            pass
        db_url = make_url(db_uri)
        print(f"[DB] Connected successfully to PostgreSQL: {db_url.database}@{db_url.host}")
        return pg_engine
    except Exception as e:
        print(f"[DB] PostgreSQL unavailable ({e}). Using local SQLite database engine.")
        sqlite_engine = create_engine(
            settings.SQLITE_URL,
            connect_args={"check_same_thread": False}
        )
        return sqlite_engine


engine = get_engine()
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)


def get_db():
    """Dependency that yields a database session for FastAPI endpoints."""
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
