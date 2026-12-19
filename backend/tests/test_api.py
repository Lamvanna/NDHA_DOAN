"""
MEKONG FOOD AI - Backend Unit & Integration Tests
Tests Authentication, Food exploration, AI Recognition, and System Health.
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


@pytest.fixture(scope="module")
def client():
    """Run FastAPI lifespan so database schema and seed data are initialized."""
    with TestClient(app) as test_client:
        yield test_client


def test_health(client):
    res = client.get("/health")
    assert res.status_code == 200
    data = res.json()
    assert data["status"] == "healthy"


def test_categories_list(client):
    res = client.get("/api/categories")
    assert res.status_code == 200
    data = res.json()
    assert len(data) >= 6
    assert any("Bún" in c["name"] for c in data)


def test_provinces_list(client):
    res = client.get("/api/provinces")
    assert res.status_code == 200
    data = res.json()
    assert len(data) == 13
    assert any(p["name"] == "Sóc Trăng" for p in data)


def test_foods_list_and_search(client):
    # 1. Full list
    res = client.get("/api/foods")
    assert res.status_code == 200
    foods = res.json()
    assert len(foods) == 25

    # 2. Search by keyword 'Sóc Trăng'
    res_search = client.get("/api/foods?search=Sóc Trăng")
    assert res_search.status_code == 200
    search_results = res_search.json()
    assert len(search_results) >= 2

    # 3. Filter Khmer specialty
    res_khmer = client.get("/api/foods?is_khmer_specialty=true")
    assert res_khmer.status_code == 200
    khmer_results = res_khmer.json()
    assert len(khmer_results) >= 5


def test_food_detail(client):
    res = client.get("/api/foods/1")
    assert res.status_code == 200
    data = res.json()
    assert data["name"] == "Bánh Cống Sóc Trăng"
    assert "cooking_guide" in data
    assert "cultural_significance" in data


def test_auth_login(client):
    # Login with seeded demo user
    res = client.post("/api/auth/login", json={
        "email": "user@mekongfood.ai",
        "password": "User@123"
    })
    assert res.status_code == 200
    data = res.json()
    assert "access_token" in data
    assert data["role"] == "user"


def test_auth_register_sequence(client):
    # Verify sequence IDs advance cleanly for new registrations
    unique_email = f"test_{uuid.uuid4().hex[:8]}@mekongfood.ai"
    res = client.post("/api/auth/register", json={
        "full_name": "Tester Mekong",
        "email": unique_email,
        "password": "TestUser@123"
    })
    assert res.status_code in (200, 201)
    data = res.json()
    assert "access_token" in data
    assert data["email"] == unique_email


def test_ai_recognition_with_image(client):
    # Generate test image
    test_img_path = os.path.join(BACKEND_DIR, "uploads", "test_sample.jpg")
    from PIL import Image
    img = Image.new("RGB", (224, 224), color=(198, 120, 45))
    img.save(test_img_path, "JPEG")

    with open(test_img_path, "rb") as f:
        res = client.post("/api/recognition/predict", files={"image": ("test_sample.jpg", f, "image/jpeg")})

    assert res.status_code == 200
    data = res.json()
    assert "status" in data
    assert "top_predictions" in data
    assert len(data["top_predictions"]) == 3
    assert "confidence_score" in data
    assert "inference_time_ms" in data
    print(f"AI Recognition Result: {data['top_predictions'][0]['class_name_vn']} ({data['percentage']}) in {data['inference_time_ms']}ms")
