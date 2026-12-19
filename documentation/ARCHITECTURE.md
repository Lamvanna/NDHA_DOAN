# HỆ THỐNG KIẾN TRÚC MEKONG FOOD AI
*(Mekong Food AI System Architecture Specification)*

---

## 1. TỔNG QUAN HỆ THỐNG

**Mekong Food AI** là hệ thống phần mềm hoàn chỉnh phục vụ nghiên cứu và ứng dụng thực tế nhận dạng món ăn truyền thống Đồng bằng sông Cửu Long (ĐBSCL) và ẩm thực Khmer Nam Bộ thông qua thị giác máy tính (Computer Vision) kết hợp học sâu (Deep Learning).

### Mục tiêu kiến trúc
- **Hiệu năng cao & Độ trễ thấp:** Xử lý nhận dạng hình ảnh trong vòng dưới 100ms trên CPU tiêu chuẩn.
- **Tính khả chuyển (Portability):** Hỗ trợ đa nền tảng (Android, iOS) thông qua Flutter; Backend độc lập nền tảng trên nền FastAPI / Python.
- **Mô đun hóa cao (Modularity):** Phân chia rõ ràng giữa tầng hiển thị (Presentation Layer), nghiệp vụ (Service Layer), dữ liệu (Data Access Layer) và trí tuệ nhân tạo (Inference Engine).
- **Khả năng mở rộng (Scalability):** Dễ dàng bổ sung thêm các món ăn mới, mở rộng tập dữ liệu và tái huấn luyện mô hình mà không ảnh hưởng đến cấu trúc mã nguồn.

---

## 2. SƠ ĐỒ TỔNG THỂ KIẾN TRÚC HỆ THỐNG (SYSTEM OVERVIEW)

```mermaid
flowchart TD
    subgraph Client_Layer ["TẦNG GIAO DIỆN KHÁCH HÀNG (CLIENT LAYER)"]
        MobileApp["📱 Mekong Food AI Mobile App\n(Flutter / Material 3 / Provider)"]
        AdminWeb["💻 Mekong Food Admin Web\n(HTML5 / Modern CSS / Vanilla JS / Chart.js)"]
    end

    subgraph Gateway_Layer ["API GATEWAY & SECURITY"]
        Nginx["🌐 Reverse Proxy / CORS / Static Files"]
        AuthMiddleware["🔑 JWT Bearer Authentication & RBAC"]
    end

    subgraph Backend_Layer ["TẦNG XỬ LÝ NGHIỆP VỤ (BACKEND FASTAPI)"]
        RouterAuth["/api/v1/auth\n(Đăng ký, Đăng nhập, Token)"]
        RouterFoods["/api/v1/foods\n(Tra cứu, Chi tiết, Lọc)"]
        RouterRecognition["/api/v1/recognition\n(Dự đoán hình ảnh, Lịch sử)"]
        RouterAdmin["/api/v1/admin\n(Dashboard, Thống kê, Quản lý)"]
        RouterUsers["/api/v1/users & favorites\n(Hồ sơ, Yêu thích)"]
    end

    subgraph AI_Engine ["TẦNG TRÍ TUỆ NHÂN TẠO (AI INFERENCE ENGINE)"]
        Preprocess["🖼️ OpenCV / Pillow Preprocessing\n(Resize 224x224, Normalize ImageNet)"]
        PyTorchModel["🧠 MobileNetV3-Small / TorchScript\n(25 Classes, Softmax Probabilities)"]
        Postprocess["📊 Top-3 Confidence Ranking\n(Threshold 0.40 Filter)"]
    end

    subgraph Database_Layer ["TẦNG CƠ SỞ DỮ LIỆU & LƯU TRỮ"]
        PostgresDB[("🐘 PostgreSQL / SQLite Engine\n(14 Tables, Foreign Keys, Indexes)")]
        Storage[("📂 Local Storage / Cloudinary\n(Uploads, Model Weights)")]
    end

    MobileApp -->|REST API Requests / Multipart Form| Nginx
    AdminWeb -->|REST API Requests / Bearer Token| Nginx
    Nginx --> AuthMiddleware
    AuthMiddleware --> RouterAuth
    AuthMiddleware --> RouterFoods
    AuthMiddleware --> RouterRecognition
    AuthMiddleware --> RouterAdmin
    AuthMiddleware --> RouterUsers

    RouterRecognition --> Preprocess
    Preprocess --> PyTorchModel
    PyTorchModel --> Postprocess
    Postprocess --> RouterRecognition

    RouterAuth --> PostgresDB
    RouterFoods --> PostgresDB
    RouterRecognition --> PostgresDB
    RouterAdmin --> PostgresDB
    RouterUsers --> PostgresDB

    RouterRecognition --> Storage
    RouterFoods --> Storage
```

---

## 3. QUY TRÌNH NHẬN DẠNG MÓN ĂN (AI RECOGNITION WORKFLOW)

Quy trình nhận dạng món ăn từ thiết bị di động đến máy chủ và trả về kết quả diễn ra tuần tự như sau:

```mermaid
sequenceDiagram
    autonumber
    actor User as Người dùng (Flutter App)
    participant UI as Giao diện Nhận dạng AI
    participant Provider as RecognitionProvider
    participant API as FastAPI Backend (/predict)
    participant Engine as AI Inference Engine
    participant DB as Database (PostgreSQL/SQLite)

    User->>UI: Chụp ảnh hoặc chọn từ Gallery
    UI->>Provider: Gửi file ảnh đã chọn
    Provider->>UI: Hiển thị AnalyzingScreen (Animation quét)
    Provider->>API: POST /api/v1/recognition/predict (Multipart Form)
    
    API->>API: Xác thực Token người dùng (Optional / Required)
    API->>Engine: Đưa file ảnh vào tiền xử lý (Resize, Normalize)
    Engine->>Engine: Chạy mô hình MobileNetV3-Small Feedforward
    Engine->>Engine: Tính Softmax xác suất & Trích xuất Top 3 nhãn
    
    alt Độ tin cậy cao nhất >= Ngưỡng 40% (0.40)
        Engine-->>API: Trả về nhãn món ăn + Tỷ lệ dự đoán Top 3
        API->>DB: Truy vấn thông tin chi tiết món ăn từ bảng `foods`
        API->>DB: Ghi bản ghi vào `recognition_history` & `recognition_results`
        API-->>Provider: 200 OK + JSON kết quả nhận dạng & thông tin món ăn
        Provider->>UI: Chuyển màn hình RecognitionResultScreen
        UI-->>User: Hiển thị tên món ăn, tỷ lệ %, Top 3 gợi ý, nguồn gốc
    else Độ tin cậy cao nhất < 40% hoặc ảnh không hợp lệ
        Engine-->>API: Trạng thái UNKNOWN (Món ăn ngoài danh mục)
        API-->>Provider: 200 OK + status="unknown" / thông báo lỗi
        Provider->>UI: Chuyển màn hình RecognitionFailedScreen
        UI-->>User: Hướng dẫn người dùng chụp lại rõ nét hơn
    end
```

---

## 4. CHI TIẾT CÁC THÀNH PHẦN HỆ THỐNG

### 4.1. Mobile Application (Flutter)
- **Kiến trúc mã nguồn:** Tổ chức theo mô hình Layered Architecture / Feature-driven:
  - `lib/config/`: Thiết lập bảng màu Theme (Mekong Green `#2E7D32`, Cream White `#FDFBF7`, Accent Orange `#FF9800`, Earth Brown `#6D4C41`), Typography và cấu hình URL API.
  - `lib/models/`: Định nghĩa các thực thể dữ liệu (`FoodModel`, `UserModel`, `CategoryModel`, `ProvinceModel`, `RecognitionResultModel`).
  - `lib/providers/`: Quản lý trạng thái ứng dụng bằng Provider (`AuthProvider`, `FoodProvider`, `FavoriteProvider`, `RecognitionProvider`, `ThemeProvider`).
  - `lib/services/`: Tầng kết nối mạng với `DioClient`, quản lý Header Authorization, Timeout và tự động fallback sang chế độ Offline Mock Data nếu Backend mất kết nối.
  - `lib/screens/`: 33 màn hình hoàn chỉnh chia làm 6 phân hệ (Auth, Home, AI Recognition, Food Detail, Profile, Extra).
  - `lib/widgets/`: Các thành phần tái sử dụng (FoodCard, SectionHeader, CachedImage,...).

### 4.2. Backend API (FastAPI)
- **Framework:** FastAPI trên nền Python 3.10+ / 3.14+, tận dụng tối đa `asyncio` và kiểm tra kiểu dữ liệu tĩnh với Pydantic v2.
- **Xác thực & Bảo mật:**
  - Chuẩn RFC 7519 JSON Web Token (JWT).
  - Thuật toán mã hóa mật khẩu Bcrypt với Salt ngẫu nhiên.
  - Phân quyền RBAC (Role-Based Access Control) cho 2 nhóm: `user` (người dùng thông thường) và `admin` (quản trị viên hệ thống).
- **Tầng ORM:** SQLAlchemy Core & ORM với cấu hình Pool Connection tối ưu, hỗ trợ tự động Fallback linh hoạt giữa PostgreSQL và SQLite.
- **Tài liệu API tự động:** OpenAPI 3.0 / Swagger UI tại `/docs` và ReDoc tại `/redoc`.

### 4.3. AI Engine (Computer Vision & Deep Learning)
- **Framework:** PyTorch 2.x, TorchVision, Pillow, OpenCV.
- **Cấu trúc mạng:** MobileNetV3-Small tùy biến (`MekongMobileNetV3`):
  - Backbone: MobileNetV3-Small được tiền huấn luyện trên ImageNet 1K (Transfer Learning).
  - Classifier Head: Gồm 3 lớp fully-connected kết hợp `Hardswish` activation, `Dropout(0.3)` và phân loại ra 25 lớp món ăn đặc trưng ĐBSCL.
- **Tối ưu hóa triển khai:** Export sang định dạng TorchScript (`mobilenetv3_mekong_script.pt`) cho phép thực thi độc lập với tốc độ cao, tiêu tốn ít RAM (dưới 6MB).
- **Bộ lọc chất lượng:** Thuật toán phát hiện dị vật / ảnh không hợp lệ dựa trên phân phối entropy và ngưỡng tin cậy xác suất $\tau = 0.40$.

### 4.4. Admin Web Dashboard
- **Công nghệ:** HTML5, CSS3 hiện đại (Grid, Flexbox, CSS Variables), JavaScript thuần (Vanilla ES6+), tích hợp thư viện vẽ biểu đồ tương tác Chart.js.
- **Giao diện:** Responsive toàn diện, hỗ trợ Dark/Light Theme, thanh điều hướng bên (Sidebar) chuyển đổi mượt mà giữa 17 phân hệ quản lý:
  - Thống kê tổng quan KPI (Số lượng món ăn, người dùng, lượt nhận dạng, tỷ lệ chính xác).
  - Quản lý CRUD Món ăn, Danh mục, 13 Tỉnh thành ĐBSCL, Nguyên liệu.
  - Theo dõi nhật ký nhận dạng trực tiếp theo thời gian thực (Live Recognition Feed).
  - Đánh giá chất lượng mô hình AI và bảng so sánh Benchmark kỹ thuật số.

---

## 5. THIẾT KẾ AN TOÀN VÀ BẢO MẬT HỆ THỐNG

1. **Bảo mật cơ sở dữ liệu:**
   - Tuyệt đối không lưu trữ mật khẩu ở dạng rõ (Plaintext). Mọi mật khẩu người dùng đều được băm bằng thuật toán `bcrypt` trước khi lưu vào bảng `users`.
   - Sử dụng Parameterized Queries thông qua SQLAlchemy ORM để loại bỏ hoàn toàn nguy cơ tấn công SQL Injection.
2. **Bảo mật giao tiếp (Transport Security):**
   - Hỗ trợ giao thức HTTPS qua SSL/TLS reverse proxy (Nginx).
   - Thiết lập CORS an toàn, chỉ cho phép các Domain và Origin được định cấu hình truy cập.
3. **Quản lý dữ liệu người dùng:**
   - Dữ liệu hình ảnh tải lên được định danh duy nhất bằng mã UUIDv4 để tránh trùng lặp và ghi đè trái phép.
   - Các API nhạy cảm của quản trị viên (`/api/v1/admin/*`) đều được bảo vệ nghiêm ngặt bằng Dependency Injection kiểm tra cờ `is_superuser = True`.
