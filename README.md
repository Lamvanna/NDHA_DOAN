# MEKONG FOOD AI - ĐỒ ÁN TỐT NGHIỆP CÔNG NGHỆ THÔNG TIN
### ỨNG DỤNG NHẬN DẠNG VÀ GIỚI THIỆU MÓN ĂN ĐỊA PHƯƠNG TỪ HÌNH ẢNH SỬ DỤNG THỊ GIÁC MÁY TÍNH
*(Specializing in Mekong Delta Cuisine & Khmer Culinary Heritage)*

---

## 🌟 GIỚI THIỆU DỰ ÁN

**Mekong Food AI** là hệ thống ứng dụng di động kết hợp Trí tuệ nhân tạo (Computer Vision & Deep Learning) và hệ thống Quản trị Web, được xây dựng hoàn chỉnh từ đầu đến cuối phục vụ đồ án tốt nghiệp cử nhân / kỹ sư ngành Công nghệ thông tin.

Dự án tập trung vào bảo tồn và quảng bá văn hóa ẩm thực đặc sắc của **13 tỉnh thành Đồng bằng sông Cửu Long (ĐBSCL)**, đặc biệt là nét văn hóa ẩm thực truyền thống của đồng bào **Khmer Nam Bộ**.

---

## 🚀 CÁC PHÂN HỆ VÀ CÔNG NGHỆ CHÍNH

### 1. Mobile App (Flutter & Dart)
- Giao diện thiết kế theo **Material Design 3**, tone màu chủ đạo: Xanh lá (`#2E7D32`), Trắng kem (`#FDFBF7`), Cam nhạt (`#FF9800`), Nâu đất (`#6D4C41`).
- Quản lý trạng thái đa tầng bằng **Provider**.
- Xử lý kết nối API với **Dio Client** tích hợp cơ chế Offline Fallback an toàn khi thuyết trình.
- **Đầy đủ 33 màn hình thực tế** thuộc 6 phân hệ (Auth, Home & Khám phá, AI Nhận dạng món ăn, Chi tiết & Nguồn gốc văn hóa, Hồ sơ cá nhân & Yêu thích, Trợ giúp & Phản hồi).
- Thanh điều hướng **Bottom Navigation Bar 5 mục** với nút AI Camera nhô cao nổi bật ở trung tâm.

### 2. Backend RESTful API (FastAPI & Python)
- Xây dựng trên nền **FastAPI**, xử lý bất đồng bộ cao tốc (`asyncio`), xác thực dữ liệu chặt chẽ bằng **Pydantic v2**.
- Xác thực người dùng bằng **JWT Token (RFC 7519)** và mã hóa mật khẩu an toàn bằng **Bcrypt**.
- Phân quyền người dùng (Role-Based Access Control) giữa `user` và `admin`.
- Tầng dữ liệu SQLAlchemy ORM hỗ trợ linh hoạt cả **PostgreSQL** và **SQLite**.
- Tự động sinh tài liệu chuẩn hóa Swagger UI tại `http://localhost:8000/docs`.

### 3. Trí tuệ nhân tạo (Computer Vision & Deep Learning)
- Tập dữ liệu chuẩn hóa **25 lớp món ăn đặc trưng ĐBSCL** (750 hình ảnh).
- Huấn luyện chuyển giao học sâu (**Transfer Learning**) trên kiến trúc **MobileNetV3-Small**.
- Đánh giá Benchmark so sánh khoa học đối chứng với **ResNet-18** và **EfficientNet-B0**.
- Trọng số tối ưu chỉ **5.89 MB**, thời gian suy luận siêu tốc **9.37 ms trên CPU**.
- Cơ chế phát hiện và cảnh báo ảnh không hợp lệ / món ăn ngoài danh mục bằng kiểm tra ngưỡng tin cậy xác suất $\tau = 0.40$.
- Đóng gói sẵn sàng sang định dạng **TorchScript** và **ONNX**.

### 4. Admin Web Dashboard (HTML5, CSS3, JS, Chart.js)
- Giao diện Responsive hiện đại, trực quan, chuyên nghiệp.
- **17 màn hình chức năng quản trị đầy đủ**: Dashboard biểu đồ trực quan (Chart.js), CRUD Món ăn, Danh mục, Tỉnh thành, Nguyên liệu, Tài khoản người dùng, Nhật ký nhận dạng AI trực tiếp, Đánh giá Benchmark mô hình AI, Phản hồi và Cài đặt.

### 5. Cơ sở dữ liệu (PostgreSQL / SQLite)
- Thiết kế chuẩn hóa 3NF gồm **14 bảng quan hệ**, khóa chính, khóa ngoại, chỉ mục index và cascade constraints.
- Nạp sẵn 100% dữ liệu hạt giống thực tế: 25 món ăn, 13 tỉnh thành Tây Nam Bộ, 6 danh mục ẩm thực, tài khoản demo.

---

## 📚 TÀI LIỆU KHOA HỌC ĐÍNH KÈM

Các tài liệu chi tiết phục vụ hội đồng bảo vệ đồ án được lưu trữ tại thư mục `documentation/`:
1. [Kiến trúc hệ thống (ARCHITECTURE.md)](file:///c:/Users/ASUS/Desktop/CN_NHA/MEKONG_FOOD_AI/documentation/ARCHITECTURE.md)
2. [Thiết kế Cơ sở dữ liệu & ERD (DATABASE_ERD.md)](file:///c:/Users/ASUS/Desktop/CN_NHA/MEKONG_FOOD_AI/documentation/DATABASE_ERD.md)
3. [Báo cáo Benchmark mô hình AI (AI_BENCHMARK_REPORT.md)](file:///c:/Users/ASUS/Desktop/CN_NHA/MEKONG_FOOD_AI/documentation/AI_BENCHMARK_REPORT.md)
4. [Hướng dẫn cài đặt & vận hành (INSTALLATION_GUIDE.md)](file:///c:/Users/ASUS/Desktop/CN_NHA/MEKONG_FOOD_AI/documentation/INSTALLATION_GUIDE.md)

---

## ⚡ HƯỚNG DẪN CHẠY NHANH DEMO

### 1. Khởi động Backend & Admin Web:
```bash
cd MEKONG_FOOD_AI/backend
python run_server.py
```
- Swagger API Docs: [http://localhost:8000/docs](http://localhost:8000/docs)
- Admin Web: [http://localhost:8000/admin](http://localhost:8000/admin) (Đăng nhập: `admin@mekongfood.ai` / `Admin@123`)

### 2. Khởi động Mobile App:
```bash
cd MEKONG_FOOD_AI/mobile_app
flutter run
```
