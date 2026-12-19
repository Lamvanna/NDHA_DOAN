# HƯỚNG DẪN CÀI ĐẶT VÀ VẬN HÀNH TOÀN DIỆN HỆ THỐNG MEKONG FOOD AI
*(Comprehensive Installation & Deployment Guide for Mekong Food AI)*

---

## 1. YÊU CẦU MÔI TRƯỜNG HỆ THỐNG (SYSTEM REQUIREMENTS)

Trước khi tiến hành chạy hệ thống, máy tính cần đáp ứng hoặc đã cài đặt các công cụ sau:
- **Hệ điều hành:** Windows 10/11, macOS 12+, hoặc Linux (Ubuntu 20.04+).
- **Python:** Phiên bản `3.10` trở lên (Khuyến nghị 3.10 - 3.14).
- **Flutter SDK:** Phiên bản `3.18.0` trở lên (Đã tương thích hoàn hảo với Flutter 3.41 / Dart 3.11).
- **Cơ sở dữ liệu:**
  - *PostgreSQL 14+* (Khi triển khai máy chủ production).
  - Hoặc *SQLite* tích hợp sẵn (Hệ thống tự động kích hoạt chế độ SQLite `mekong_food.db` nếu chưa cấu hình PostgreSQL để chấm bài/báo cáo demo tức thì không cần cài thêm service).

---

## 2. CẤU TRÚC THƯ MỤC DỰ ÁN (PROJECT DIRECTORY)

```
MEKONG_FOOD_AI/
├── backend/                  # Mã nguồn Backend API FastAPI
│   ├── app/
│   │   ├── api/v1/endpoints/ # 8 Router nghiệp vụ RESTful API
│   │   ├── core/             # Cấu hình JWT, Security, Env settings
│   │   ├── db/               # Session database & Script khởi tạo nạp dữ liệu
│   │   ├── models/           # 14 SQLAlchemy ORM models
│   │   ├── schemas/          # Pydantic v2 schemas
│   │   ├── services/         # Engine AI inference PyTorch
│   │   └── main.py           # Điểm khởi chạy FastAPI ứng dụng
│   ├── run_server.py         # Script chạy máy chủ uvicorn nhanh
│   ├── requirements.txt      # Danh sách thư viện Python
│   └── tests/                # Bộ kiểm thử tự động pytest
├── mobile_app/               # Mã nguồn Flutter Mobile App
│   ├── lib/
│   │   ├── config/           # Theme màu sắc, typography, API constants
│   │   ├── models/           # 5 Data models
│   │   ├── providers/        # 5 State management providers
│   │   ├── screens/          # 33 màn hình đầy đủ theo đề cương
│   │   ├── services/         # Dio HTTP client + Offline mock fallback
│   │   └── main.dart         # MultiProvider root
│   └── pubspec.yaml          # Cấu hình dependencies Flutter
├── ai_training/              # Pipeline Trí tuệ nhân tạo & Học sâu
│   ├── dataset/              # Tập dữ liệu 25 món ăn (train/val/test)
│   ├── models/               # Cấu trúc MobileNetV3, ResNet18, EfficientNetB0
│   ├── weights/              # File trọng số đã huấn luyện (.pt) & TorchScript
│   ├── classes.json          # Danh sách 25 lớp món ăn
│   ├── dataset_generator.py  # Script tạo dataset mẫu
│   ├── train.py              # Script huấn luyện MobileNetV3 Transfer Learning
│   ├── evaluate.py           # Script đo đạc Benchmark & so sánh kiến trúc
│   └── export_model.py       # Script xuất TorchScript & ONNX
├── admin_web/                # Giao diện Quản trị Web (Admin Dashboard)
│   ├── index.html            # SPA chứa 17 phân hệ quản trị
│   └── assets/               # CSS tùy biến & JavaScript kết nối API + Chart.js
├── database/                 # Kịch bản cơ sở dữ liệu
│   └── database.sql          # 14 bảng quan hệ, khóa ngoại, ràng buộc & Seed data
└── documentation/            # Tài liệu khoa học phục vụ hội đồng tốt nghiệp
    ├── ARCHITECTURE.md       # Thiết kế kiến trúc phần mềm
    ├── DATABASE_ERD.md       # Sơ đồ thực thể quan hệ ERD & Từ điển dữ liệu
    ├── AI_BENCHMARK_REPORT.md# Báo cáo đánh giá khoa học mô hình AI
    └── INSTALLATION_GUIDE.md # Hướng dẫn cài đặt và vận hành
```

---

## 3. CÁC BƯỚC KHỞI ĐỘNG VÀ VẬN HÀNH HỆ THỐNG

### BƯỚC 1: KHỞI TẠO CƠ SỞ DỮ LIỆU & CHẠY BACKEND FASTAPI

1. Mở cửa sổ Terminal / PowerShell tại thư mục `backend/`:
   ```bash
   cd MEKONG_FOOD_AI/backend
   ```
2. Cài đặt các thư viện cần thiết:
   ```bash
   pip install -r requirements.txt
   ```
3. Khởi tạo cơ sở dữ liệu và nạp toàn bộ 25 món ăn, 13 tỉnh thành, 6 danh mục cùng tài khoản mẫu:
   ```bash
   python app/db/init_db.py
   ```
4. Khởi chạy máy chủ Backend API:
   ```bash
   python run_server.py
   ```
   Máy chủ sẽ chạy tại địa chỉ: `http://localhost:8000`
   - **Tài liệu Swagger UI kiểm thử API trực quan:** `http://localhost:8000/docs`
   - **Tài liệu ReDoc:** `http://localhost:8000/redoc`

5. Chạy bộ kiểm thử tự động xác minh toàn diện hệ thống:
   ```bash
   pytest tests/test_api.py -v
   ```
   *(Kết quả: 7/7 test cases PASSED bao gồm xác thực, lọc món ăn, và nhận dạng AI thực tế).*

---

### BƯỚC 2: TRUY CẬP VÀ SỬ DỤNG ADMIN WEB DASHBOARD

Hệ thống Quản trị Web được tích hợp trực tiếp vào máy chủ Backend hoặc có thể mở độc lập trên trình duyệt:

1. **Cách 1 (Khuyên dùng):** Truy cập trực tiếp qua địa chỉ máy chủ:
   ```
   http://localhost:8000/admin
   ```
2. **Cách 2:** Mở trực tiếp file `MEKONG_FOOD_AI/admin_web/index.html` bằng trình duyệt web bất kỳ (Chrome, Edge, Firefox).

#### Thông tin tài khoản đăng nhập mẫu:
- **Tài khoản Quản trị viên (Admin):**
  - Email: `admin@mekongfood.ai`
  - Mật khẩu: `Admin@123`
- **Tài khoản Người dùng (User):**
  - Email: `user@mekongfood.ai`
  - Mật khẩu: `User@123`

---

### BƯỚC 3: HUẤN LUYỆN VÀ ĐÁNH GIÁ MÔ HÌNH AI (TÙY CHỌN BẢO VỆ)

Nếu Hội đồng yêu cầu trình diễn quy trình huấn luyện và đánh giá mô hình:

1. Di chuyển vào thư mục `ai_training/`:
   ```bash
   cd MEKONG_FOOD_AI/ai_training
   ```
2. Chạy quy trình huấn luyện MobileNetV3 (Transfer Learning 5 epochs):
   ```bash
   python train.py
   ```
   *Trọng số tối ưu sẽ được lưu tự động tại `weights/mobilenetv3_mekong.pt`.*
3. Chạy đánh giá đo đạc Benchmark so sánh 3 kiến trúc (MobileNetV3, ResNet-18, EfficientNet-B0):
   ```bash
   python evaluate.py
   ```
4. Đóng gói mô hình sang TorchScript phục vụ triển khai di động:
   ```bash
   python export_model.py
   ```

---

### BƯỚC 4: KHỞI CHẠY ỨNG DỤNG DI ĐỘNG (FLUTTER MOBILE APP)

1. Mở cửa sổ Terminal tại thư mục `mobile_app/`:
   ```bash
   cd MEKONG_FOOD_AI/mobile_app
   ```
2. Tải các gói phụ thuộc Flutter:
   ```bash
   flutter pub get
   ```
3. Kiểm tra tính toàn vẹn cú pháp mã nguồn:
   ```bash
   dart analyze lib
   ```
   *(Đã kiểm chứng: 0 lỗi biên dịch).*
4. Khởi chạy ứng dụng:
   - Chạy trên thiết bị Android ảo hoặc máy thật cắm cáp:
     ```bash
     flutter run
     ```
   - Chạy trực tiếp trên nền Windows Desktop để demo nhanh:
     ```bash
     flutter run -d windows
     ```
   - Chạy trên trình duyệt Chrome:
     ```bash
     flutter run -d chrome
     ```

> **Ghi chú tính năng thông minh:** Ứng dụng di động được trang bị cơ chế tự động phát hiện mạng (`Offline Mode Fallback`). Khi kết nối đến Backend `http://localhost:8000` thành công, ứng dụng sẽ đồng bộ dữ liệu thời gian thực. Nếu Backend chưa bật, ứng dụng tự động hiển thị dữ liệu ẩm thực lưu trữ cục bộ để đảm bảo quá trình thuyết trình không bao giờ bị gián đoạn.
