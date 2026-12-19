# THIẾT KẾ CƠ SỞ DỮ LIỆU & SƠ ĐỒ THỰC THỂ QUAN HỆ (ERD)
*(Database Design & Entity Relationship Diagram - Mekong Food AI)*

---

## 1. TỔNG QUAN HỆ THỐNG CƠ SỞ DỮ LIỆU

Hệ thống cơ sở dữ liệu của **Mekong Food AI** được thiết kế chuẩn hóa theo dạng chuẩn 3 (3NF) trên hệ quản trị cơ sở dữ liệu **PostgreSQL** (có hỗ trợ SQLite dự phòng cho môi trường kiểm thử cục bộ). 

Cơ sở dữ liệu gồm **14 bảng quan hệ**, phản ánh đầy đủ các đối tượng quản lý người dùng, phân quyền, dữ liệu ẩm thực, nguồn gốc văn hóa địa phương, nguyên liệu, quy trình nhận dạng trí tuệ nhân tạo, tương tác người dùng và quản trị hệ thống.

---

## 2. SƠ ĐỒ THỰC THỂ QUAN HỆ (MERMAID ERD)

```mermaid
erDiagram
    ROLES ||--o{ USERS : "has"
    USERS ||--o{ RECOGNITION_HISTORY : "performs"
    USERS ||--o{ FAVORITES : "saves"
    USERS ||--o{ NOTIFICATIONS : "receives"
    USERS ||--o{ FEEDBACKS : "sends"

    PROVINCES ||--o{ FOODS : "origin_of"
    CATEGORIES ||--o{ FOODS : "classifies"
    FOODS ||--o{ FOOD_IMAGES : "contains"
    FOODS ||--o{ FAVORITES : "bookmarked_by"
    FOODS ||--o{ RECOGNITION_RESULTS : "matched_in"

    FOODS ||--o{ FOOD_INGREDIENTS : "composed_of"
    INGREDIENTS ||--o{ FOOD_INGREDIENTS : "used_in"

    RECOGNITION_HISTORY ||--o{ RECOGNITION_RESULTS : "yields"
    AI_MODELS ||--o{ RECOGNITION_HISTORY : "evaluated_by"

    ROLES {
        int id PK
        string name UK "Tên quyền (admin, user)"
        string description "Mô tả vai trò"
    }

    USERS {
        int id PK
        string email UK "Địa chỉ email đăng nhập"
        string password_hash "Mật khẩu mã hóa Bcrypt"
        string full_name "Họ và tên"
        string avatar_url "Ảnh đại diện"
        boolean is_active "Trạng thái kích hoạt"
        boolean is_superuser "Quyền quản trị viên tối cao"
        int role_id FK "Liên kết roles.id"
        datetime created_at "Thời gian tạo tài khoản"
    }

    CATEGORIES {
        int id PK
        string name UK "Tên danh mục (Món nước, Bánh ngọt...)"
        string slug UK "Định danh URL thân thiện"
        string icon_name "Biểu tượng Material Design"
        string description "Mô tả ngắn"
    }

    PROVINCES {
        int id PK
        string name UK "Tên tỉnh thành (Cần Thơ, Sóc Trăng...)"
        string code UK "Mã tỉnh (CT, ST, AG...)"
        string region "Vùng miền (ĐBSCL)"
        string description "Đặc điểm văn hóa du lịch"
    }

    FOODS {
        int id PK
        string name "Tên món ăn tiếng Việt"
        string name_khmer "Tên món ăn tiếng Khmer (nếu có)"
        string slug UK "Định danh duy nhất"
        string description "Mô tả tổng quát"
        string highlight "Đặc điểm nổi bật hương vị"
        string origin_culture "Lịch sử nguồn gốc & Giá trị văn hóa"
        string recipe "Quy trình chế biến chi tiết"
        string primary_image_url "Ảnh đại diện chính"
        float price_range_min "Giá thấp nhất ước tính (VNĐ)"
        float price_range_max "Giá cao nhất ước tính (VNĐ)"
        int category_id FK "Liên kết categories.id"
        int province_id FK "Liên kết provinces.id"
        boolean is_featured "Món ăn nổi bật"
        boolean is_khmer_specialty "Đặc sản văn hóa Khmer"
        datetime created_at "Ngày thêm vào hệ thống"
    }

    FOOD_IMAGES {
        int id PK
        int food_id FK "Liên kết foods.id"
        string image_url "Đường dẫn hình ảnh"
        string caption "Chú thích ảnh"
        boolean is_cover "Ảnh bìa"
    }

    INGREDIENTS {
        int id PK
        string name UK "Tên nguyên liệu (Mắm bò hóc, Thốt nốt...)"
        string description "Mô tả nguyên liệu"
    }

    FOOD_INGREDIENTS {
        int id PK
        int food_id FK "Liên kết foods.id"
        int ingredient_id FK "Liên kết ingredients.id"
        string quantity "Định lượng (ví dụ: 200g, 2 thìa)"
        boolean is_main "Nguyên liệu chủ đạo"
    }

    AI_MODELS {
        int id PK
        string name UK "Tên phiên bản mô hình (MobileNetV3_v1.0)"
        string architecture "Kiến trúc (MobileNetV3-Small)"
        string weights_path "Đường dẫn file trọng số (.pt / .onnx)"
        float accuracy "Độ chính xác Top-1 trên tập kiểm thử (%)"
        float top3_accuracy "Độ chính xác Top-3 (%)"
        boolean is_active "Mô hình đang được kích hoạt nhận dạng"
        datetime created_at "Thời gian đóng gói mô hình"
    }

    RECOGNITION_HISTORY {
        int id PK
        int user_id FK "Liên kết users.id (cho phép NULL nếu ẩn danh)"
        int ai_model_id FK "Liên kết ai_models.id"
        string image_path "Đường dẫn ảnh đã chụp / tải lên"
        float inference_time_ms "Thời gian suy luận (mili-giây)"
        string status "Trạng thái (success, unknown, error)"
        datetime created_at "Thời điểm gửi yêu cầu nhận dạng"
    }

    RECOGNITION_RESULTS {
        int id PK
        int history_id FK "Liên kết recognition_history.id"
        int food_id FK "Liên kết foods.id"
        int rank "Thứ hạng xác suất (1, 2, 3)"
        float confidence "Độ tin cậy dự đoán (0.00 đến 1.00)"
    }

    FAVORITES {
        int id PK
        int user_id FK "Liên kết users.id"
        int food_id FK "Liên kết foods.id"
        datetime created_at "Thời điểm lưu yêu thích"
    }

    NOTIFICATIONS {
        int id PK
        int user_id FK "Liên kết users.id"
        string title "Tiêu đề thông báo"
        string message "Nội dung chi tiết"
        boolean is_read "Trạng thái đã đọc"
        datetime created_at "Thời điểm gửi thông báo"
    }

    FEEDBACKS {
        int id PK
        int user_id FK "Liên kết users.id (cho phép NULL)"
        string email "Email người phản hồi"
        string content "Nội dung phản hồi / góp ý"
        int rating "Đánh giá sao (1-5)"
        datetime created_at "Thời gian gửi"
    }
```

---

## 3. TỪ ĐIỂN DỮ LIỆU CHI TIẾT (DATA DICTIONARY)

### 3.1. Bảng `roles` (Vai trò người dùng)
| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `id` | SERIAL / INTEGER | PRIMARY KEY | Khóa chính tự tăng |
| `name` | VARCHAR(50) | NOT NULL, UNIQUE | Tên quyền hệ thống (`admin`, `user`) |
| `description` | TEXT | NULLABLE | Mô tả chi tiết chức năng vai trò |

### 3.2. Bảng `users` (Tài khoản người dùng)
| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `id` | SERIAL / INTEGER | PRIMARY KEY | Khóa chính tự tăng |
| `email` | VARCHAR(255) | NOT NULL, UNIQUE, INDEX | Địa chỉ thư điện tử xác thực |
| `password_hash`| VARCHAR(255) | NOT NULL | Mật khẩu băm an toàn Bcrypt |
| `full_name` | VARCHAR(150) | NOT NULL | Họ và tên hiển thị của người dùng |
| `avatar_url` | VARCHAR(500) | NULLABLE | Đường dẫn ảnh đại diện cá nhân |
| `is_active` | BOOLEAN | DEFAULT TRUE | Cờ cho phép tài khoản hoạt động |
| `is_superuser`| BOOLEAN | DEFAULT FALSE | Cờ xác định quyền quản trị viên |
| `role_id` | INTEGER | FOREIGN KEY -> roles(id) | Liên kết vai trò người dùng |
| `created_at` | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | Thời điểm đăng ký tài khoản |

### 3.3. Bảng `categories` (Danh mục phân loại món ăn)
| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `id` | SERIAL / INTEGER | PRIMARY KEY | Khóa chính tự tăng |
| `name` | VARCHAR(100) | NOT NULL, UNIQUE | Tên danh mục (Món Nước, Món Bánh,...) |
| `slug` | VARCHAR(100) | NOT NULL, UNIQUE, INDEX | Định danh chuẩn hóa URL |
| `icon_name` | VARCHAR(50) | DEFAULT 'fastfood' | Mã Icon Material Design |
| `description` | TEXT | NULLABLE | Mô tả tổng quan về danh mục |

### 3.4. Bảng `provinces` (13 Tỉnh thành ĐBSCL)
| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `id` | SERIAL / INTEGER | PRIMARY KEY | Khóa chính tự tăng |
| `name` | VARCHAR(100) | NOT NULL, UNIQUE | Tên tỉnh/thành phố (Cần Thơ, Sóc Trăng,...) |
| `code` | VARCHAR(10) | NOT NULL, UNIQUE | Ký hiệu viết tắt (CT, ST, AG,...) |
| `region` | VARCHAR(100) | DEFAULT 'Đồng bằng sông Cửu Long' | Vùng miền địa lý |
| `description` | TEXT | NULLABLE | Nét đặc trưng văn hóa ẩm thực địa phương |

### 3.5. Bảng `foods` (Thông tin chi tiết món ăn)
| Tên cột | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `id` | SERIAL / INTEGER | PRIMARY KEY | Khóa chính tự tăng |
| `name` | VARCHAR(200) | NOT NULL | Tên món ăn tiếng Việt |
| `name_khmer` | VARCHAR(200) | NULLABLE | Tên món ăn phiên âm Khmer Nam Bộ |
| `slug` | VARCHAR(200) | NOT NULL, UNIQUE, INDEX | Chuỗi định danh dùng cho AI nhãn & URL |
| `description` | TEXT | NOT NULL | Giới thiệu sơ lược món ăn |
| `highlight` | TEXT | NULLABLE | Đặc trưng hương vị, cách thưởng thức |
| `origin_culture`| TEXT | NULLABLE | Nguồn gốc lịch sử và giá trị truyền thống |
| `recipe` | TEXT | NULLABLE | Hướng dẫn nguyên liệu & các bước nấu nướng |
| `primary_image_url`| VARCHAR(500) | NULLABLE | Ảnh đại diện chính độ nét cao |
| `price_range_min`| NUMERIC(10,2) | DEFAULT 0 | Mức giá thấp nhất (VNĐ) |
| `price_range_max`| NUMERIC(10,2) | DEFAULT 0 | Mức giá cao nhất (VNĐ) |
| `category_id` | INTEGER | FOREIGN KEY -> categories(id) | Nhóm món ăn |
| `province_id` | INTEGER | FOREIGN KEY -> provinces(id) | Tỉnh thành xuất xứ |
| `is_featured` | BOOLEAN | DEFAULT FALSE | Đánh dấu hiển thị trang chủ |
| `is_khmer_specialty`| BOOLEAN | DEFAULT FALSE | Đánh dấu văn hóa Khmer đặc trưng |
| `created_at` | TIMESTAMP | DEFAULT CURRENT_TIMESTAMP | Ngày khởi tạo dữ liệu |

### 3.6. Bảng `recognition_history` & `recognition_results` (Nhật ký AI)
- **`recognition_history`:** Lưu trữ ảnh người dùng gửi lên, thời gian suy luận (latency ms), trạng thái thành công/thất bại, và liên kết tài khoản.
- **`recognition_results`:** Lưu trữ danh sách Top 3 kết quả nhận dạng kèm tỷ lệ xác suất (confidence từ 0.00 đến 1.00) và xếp hạng (rank 1, 2, 3). Có quan hệ `CASCADE DELETE` với `recognition_history`.

---

## 4. DỮ LIỆU KHỞI TẠO (SEED DATA)

Cơ sở dữ liệu đã được nạp sẵn 100% dữ liệu mẫu thực tế, bao gồm:
1. **13 Tỉnh thành Tây Nam Bộ:** Cần Thơ, An Giang, Sóc Trăng, Trà Vinh, Kiên Giang, Bến Tre, Tiền Giang, Hậu Giang, Bạc Liêu, Cà Mau, Vĩnh Long, Đồng Tháp, Long An.
2. **6 Danh mục ẩm thực phong phú:** Món Nước, Món Bánh Dân Gian, Món Ăn Chơi & Điểm Tâm, Món Gỏi & Cuốn, Món Cơm & Cháo, Món Lẩu & Kho.
3. **25 Món ăn đặc sản tiêu biểu:**
   - *Bánh cống Sóc Trăng, Bún nước lèo Sóc Trăng/Trà Vinh, Bánh pía Sóc Trăng, Bún mắm Châu Đốc, Lẩu mắm Cần Thơ, Bánh xèo miền Tây, Bánh tét lá cẩm, Hủ tiếu Mỹ Tho, Bánh bò thốt nốt Châu Đốc, Bánh ít trần, Cốm dẹp Khmer Nam Bộ (Ombok), Canh xim-lo Khmer, Bún kèn Hà Tiên, Lẩu cá linh bông điên điển, Cá lóc nướng trui, Chuối nướng mỡ hành, Bánh da lợn Bến Tre, Nem Lai Vung, Bánh khọt miền Tây, Gà đốt Ô Thum Tri Tôn, Cháo lòng Cái Tắc, Bánh tằm bì Bạc Liêu, Hủ tiếu Sa Đéc, Bún cá Kiên Giang, Bánh canh Bến Có Trà Vinh.*
