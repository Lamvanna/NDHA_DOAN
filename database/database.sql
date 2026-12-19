-- ====================================================================
-- MEKONG FOOD AI - DATABASE SCHEMA (PostgreSQL / Relational SQL)
-- Đồ án tốt nghiệp: Nhận dạng và giới thiệu món ăn Đồng bằng sông Cửu Long & Khmer Nam Bộ
-- ====================================================================

-- 1. BẢNG ROLES (Phân quyền người dùng)
CREATE TABLE IF NOT EXISTS roles (
    id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(255),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 2. BẢNG USERS (Người dùng hệ thống)
CREATE TABLE IF NOT EXISTS users (
    id SERIAL PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    hashed_password VARCHAR(255) NOT NULL,
    avatar_url VARCHAR(500),
    phone VARCHAR(20),
    is_active BOOLEAN DEFAULT TRUE,
    role_id INTEGER NOT NULL REFERENCES roles(id) ON DELETE RESTRICT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 3. BẢNG CATEGORIES (Danh mục ẩm thực)
CREATE TABLE IF NOT EXISTS categories (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    slug VARCHAR(120) NOT NULL UNIQUE,
    icon VARCHAR(100),
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 4. BẢNG PROVINCES (13 tỉnh thành ĐBSCL & vùng phụ cận)
CREATE TABLE IF NOT EXISTS provinces (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    slug VARCHAR(120) NOT NULL UNIQUE,
    region VARCHAR(100) DEFAULT 'Đồng bằng sông Cửu Long',
    specialty_overview TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 5. BẢNG FOODS (Món ăn đặc sản Mekong & Khmer)
CREATE TABLE IF NOT EXISTS foods (
    id SERIAL PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    khmer_name VARCHAR(200),
    slug VARCHAR(220) NOT NULL UNIQUE,
    ai_class_label VARCHAR(100) NOT NULL UNIQUE,
    short_description TEXT NOT NULL,
    description TEXT NOT NULL,
    flavor_profile VARCHAR(255),
    cooking_guide TEXT,
    origin_history TEXT,
    cultural_significance TEXT,
    price_range VARCHAR(100),
    serving_style VARCHAR(255),
    is_khmer_specialty BOOLEAN DEFAULT FALSE,
    is_featured BOOLEAN DEFAULT FALSE,
    view_count INTEGER DEFAULT 0,
    recognition_count INTEGER DEFAULT 0,
    category_id INTEGER NOT NULL REFERENCES categories(id) ON DELETE CASCADE,
    province_id INTEGER REFERENCES provinces(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 6. BẢNG FOOD_IMAGES (Hình ảnh món ăn)
CREATE TABLE IF NOT EXISTS food_images (
    id SERIAL PRIMARY KEY,
    food_id INTEGER NOT NULL REFERENCES foods(id) ON DELETE CASCADE,
    image_url VARCHAR(500) NOT NULL,
    caption VARCHAR(255),
    is_primary BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 7. BẢNG INGREDIENTS (Nguyên liệu)
CREATE TABLE IF NOT EXISTS ingredients (
    id SERIAL PRIMARY KEY,
    name VARCHAR(150) NOT NULL UNIQUE,
    type VARCHAR(100),
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 8. BẢNG FOOD_INGREDIENTS (Liên kết món ăn - nguyên liệu)
CREATE TABLE IF NOT EXISTS food_ingredients (
    food_id INTEGER NOT NULL REFERENCES foods(id) ON DELETE CASCADE,
    ingredient_id INTEGER NOT NULL REFERENCES ingredients(id) ON DELETE CASCADE,
    quantity VARCHAR(100),
    is_key_ingredient BOOLEAN DEFAULT FALSE,
    PRIMARY KEY (food_id, ingredient_id)
);

-- 9. BẢNG RECOGNITION_HISTORY (Lịch sử nhận dạng AI)
CREATE TABLE IF NOT EXISTS recognition_history (
    id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(id) ON DELETE SET NULL,
    input_image_path VARCHAR(500) NOT NULL,
    predicted_food_id INTEGER REFERENCES foods(id) ON DELETE SET NULL,
    predicted_label VARCHAR(100) NOT NULL,
    confidence_score FLOAT NOT NULL,
    model_version VARCHAR(50) DEFAULT 'MobileNetV3-Mekong-v1.0',
    status VARCHAR(50) DEFAULT 'SUCCESS',
    inference_time_ms FLOAT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 10. BẢNG RECOGNITION_RESULTS (Top-K dự đoán chi tiết)
CREATE TABLE IF NOT EXISTS recognition_results (
    id SERIAL PRIMARY KEY,
    history_id INTEGER NOT NULL REFERENCES recognition_history(id) ON DELETE CASCADE,
    rank INTEGER NOT NULL,
    food_id INTEGER REFERENCES foods(id) ON DELETE SET NULL,
    class_label VARCHAR(100) NOT NULL,
    class_name_vn VARCHAR(200) NOT NULL,
    probability FLOAT NOT NULL
);

-- 11. BẢNG FAVORITES (Món ăn yêu thích)
CREATE TABLE IF NOT EXISTS favorites (
    id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    food_id INTEGER NOT NULL REFERENCES foods(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (user_id, food_id)
);

-- 12. BẢNG NOTIFICATIONS (Thông báo người dùng)
CREATE TABLE IF NOT EXISTS notifications (
    id SERIAL PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    title VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    type VARCHAR(50) DEFAULT 'INFO',
    is_read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 13. BẢNG FEEDBACKS (Góp ý, phản hồi)
CREATE TABLE IF NOT EXISTS feedbacks (
    id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(id) ON DELETE SET NULL,
    food_id INTEGER REFERENCES foods(id) ON DELETE SET NULL,
    rating INTEGER CHECK (rating >= 1 AND rating <= 5),
    comment TEXT NOT NULL,
    contact_email VARCHAR(150),
    status VARCHAR(50) DEFAULT 'PENDING',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- 14. BẢNG AI_MODELS (Quản lý các phiên bản mô hình AI)
CREATE TABLE IF NOT EXISTS ai_models (
    id SERIAL PRIMARY KEY,
    model_name VARCHAR(100) NOT NULL,
    architecture VARCHAR(100) NOT NULL,
    version VARCHAR(50) NOT NULL UNIQUE,
    accuracy_top1 FLOAT NOT NULL,
    accuracy_top3 FLOAT NOT NULL,
    f1_score FLOAT NOT NULL,
    file_path VARCHAR(500) NOT NULL,
    is_active BOOLEAN DEFAULT FALSE,
    parameters_count INTEGER,
    size_mb FLOAT,
    trained_epochs INTEGER,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- INDEXES CHO HIỆU NĂNG TRUY VẤN
CREATE INDEX IF NOT EXISTS idx_foods_category ON foods(category_id);
CREATE INDEX IF NOT EXISTS idx_foods_province ON foods(province_id);
CREATE INDEX IF NOT EXISTS idx_foods_label ON foods(ai_class_label);
CREATE INDEX IF NOT EXISTS idx_recognition_user ON recognition_history(user_id);
CREATE INDEX IF NOT EXISTS idx_favorites_user ON favorites(user_id);

-- ====================================================================
-- DỮ LIỆU MẪU (SEED DATA)
-- ====================================================================

-- 1. ROLES
INSERT INTO roles (id, name, description) VALUES
(1, 'admin', 'Quản trị viên toàn quyền hệ thống'),
(2, 'user', 'Người dùng thông thường trên thiết bị di động')
ON CONFLICT (id) DO NOTHING;

-- 2. USERS (Mật khẩu mặc định: 'Admin@123' và 'User@123', hash bcrypt)
INSERT INTO users (id, full_name, email, hashed_password, role_id, is_active) VALUES
(1, 'Quản Trị Viên Mekong Food', 'admin@mekongfood.ai', '$2b$12$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQoeG6Lruj3vjPGga31lW', 1, TRUE),
(2, 'Nguyễn Văn Nam', 'user@mekongfood.ai', '$2b$12$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQoeG6Lruj3vjPGga31lW', 2, TRUE)
ON CONFLICT (id) DO NOTHING;

-- 3. CATEGORIES
INSERT INTO categories (id, name, slug, icon, description) VALUES
(1, 'Món Bún & Nước Dùng', 'mon-bun-nuoc-dung', 'soup_kitchen', 'Các món bún nước lèo, bún mắm, bún kèn trứ danh phương Nam'),
(2, 'Bánh Dân Gian', 'banh-dan-gian', 'bakery_dining', 'Bánh cống, bánh xèo, bánh tằm bì, bánh ít trần đậm vị quê'),
(3, 'Đặc Sản Khmer Nam Bộ', 'dac-san-khmer', 'temple_buddhist', 'Ẩm thực tâm linh và truyền thống của đồng bào dân tộc Khmer'),
(4, 'Món Lẩu & Canh Đồng', 'mon-lau-canh-dong', 'ramen_dining', 'Lẩu mắm, canh chua cá linh sông nước mùa nước nổi'),
(5, 'Món Nướng & Dân Dã', 'mon-nuong-dan-da', 'outdoor_grill', 'Cá lóc nướng trui, gà nướng đất sét đậm chất đồng quê'),
(6, 'Chè & Món Tráng Miệng', 'che-trang-mieng', 'icecream', 'Chè thốt nốt, chuối nếp nướng ngọt bùi cốt dừa')
ON CONFLICT (id) DO NOTHING;

-- 4. PROVINCES (13 tỉnh ĐBSCL)
INSERT INTO provinces (id, name, slug, specialty_overview) VALUES
(1, 'Sóc Trăng', 'soc-trang', 'Cái nôi văn hóa Khmer với bánh cống, bún nước lèo và bánh pía trứ danh'),
(2, 'Trà Vinh', 'tra-vinh', 'Miền đất cổ thụ với bún nước lèo, bánh tét Trà Cuôn và cốm dẹp Om bok'),
(3, 'An Giang', 'an-giang', 'Xứ sở thốt nốt Bảy Núi, bún cá Châu Đốc và gỏi sầu đâu cá sặc'),
(4, 'Cần Thơ', 'can-tho', 'Tây Đô hoa lệ với lẩu mắm Ninh Kiều, vịt nấu chao và bánh cống'),
(5, 'Đồng Tháp', 'dong-thap', 'Đất sen hồng với hủ tiếu Sa Đéc danh tiếng và cá lóc nướng trui lá sen'),
(6, 'Tiền Giang', 'tien-giang', 'Cửa ngõ miền Tây với hủ tiếu Mỹ Tho gia truyền'),
(7, 'Kiên Giang', 'kien-giang', 'Miền biển đảo với bún kèn Hà Tiên, nước mắm Phú Quốc'),
(8, 'Bạc Liêu', 'bac-lieu', 'Xứ công tử Bạc Liêu với bánh tằm bì, bún xào nem nướng'),
(9, 'Cà Mau', 'ca-mau', 'Cực Nam Tổ quốc với cua Năm Căn, mắm ba khía Rạch Gốc'),
(10, 'Bến Tre', 'ben-tre', 'Xứ sở dừa với bánh tráng Mỹ Lồng, kẹo dừa và gỏi củ hủ dừa'),
(11, 'Vĩnh Long', 'vinh-long', 'Vương quốc trái cây và cá cháy Tích Thiện, khoai lang nướng mắm'),
(12, 'Hậu Giang', 'hau-giang', 'Đặc sản cá thát lát Ngã Bảy, khóm Cầu Đúc'),
(13, 'Long An', 'long-an', 'Cửa ngõ ĐBSCL với lạp xưởng tươi Cần Đước, gạo nàng thơm Chợ Đào')
ON CONFLICT (id) DO NOTHING;

-- 5. FOODS (25 Món Ăn Tiêu Biểu Cho Nhận Dạng AI)
INSERT INTO foods (id, name, khmer_name, slug, ai_class_label, short_description, description, flavor_profile, cooking_guide, origin_history, cultural_significance, price_range, serving_style, is_khmer_specialty, is_featured, category_id, province_id) VALUES
(1, 'Bánh Cống Sóc Trăng', 'Nhum Cong', 'banh-cong-soc-trang', 'banh_cong', 
 'Bánh chiên giòn rụm với đậu xanh, thịt băm và tôm tươi nguyên con.',
 'Bánh cống (hay bánh cóng) là đặc sản nức tiếng của đồng bào Khmer và người Hoa tại Sóc Trăng. Chiếc bánh hình trụ sâu lòng như chiếc cóng đong dầu, giòn rụm bên ngoài, bùi béo bên trong nhờ đậu xanh và củ sắn, nổi bật trên mặt là con tôm đỏ au.',
 'Giòn rụm, béo bùi đậu xanh, ngọt thịt tôm tươi, chua ngọt nước mắm gừng',
 'Pha bột gạo và bột đậu nành. Đổ lớp bột vào cóng, cho thịt heo băm xào củ sắn, thêm đậu xanh hấp chín, phủ lớp bột rồi đặt tôm lên trên. Nhúng ngập chảo dầu sôi đến khi bánh vàng giòn.',
 'Bánh xuất phát từ xã Đại Tâm, huyện Mỹ Xuyên, tỉnh Sóc Trăng - vùng đất định cư lâu đời của người Khmer. Tên gọi bắt nguồn từ chiếc khuôn chiên hình ống cóng.',
 'Biểu tượng của sự giao thoa văn hóa ẩm thực Kinh - Khmer - Hoa tại vùng châu thổ Sóc Trăng.',
 '15.000 - 30.000 VNĐ / phần', 'Ăn kèm rau sống (cải xanh, đọt xoài, xà lách) chấm nước mắm chua ngọt', TRUE, TRUE, 2, 1),

(2, 'Bún Nước Lèo Sóc Trăng', 'Num Banh Chok', 'bun-nuoc-leo-soc-trang', 'bun_nuoc_leo',
 'Món bún trứ danh với nước lèo nấu từ mắm bò hóc (prohok) và ngải bún.',
 'Bún nước lèo là linh hồn ẩm thực miền Tây Nam Bộ, nổi tiếng nhất tại Sóc Trăng và Trà Vinh. Nước dùng trong veo nhưng đậm đà nhờ sự kết hợp giữa mắm prohok, sả cây đập dập và củ ngải bún giã nhỏ khử mùi tanh.',
 'Thanh ngọt, thơm nồng ngải bún và sả, đậm đà vị mắm đặc trưng nhưng không gắt',
 'Rã mắm bò hóc lấy nước cốt. Hầm xương heo, cá lóc đồng luộc gỡ thịt, sả và củ ngải bún giã nhuyễn cho vào nồi nước dùng nấu lửa riu riu.',
 'Gốc từ món Num Banh Chok của người Khmer, theo thời gian người Việt và người Hoa biến tấu thêm thịt heo quay, tép đất.',
 'Món ăn đại diện cho tinh thần đoàn kết ba dân tộc anh em Kinh - Khmer - Hoa sống chan hòa bên dòng Hậu Giang.',
 '30.000 - 50.000 VNĐ / tô', 'Ăn nóng cùng bắp chuối bào, giá đỗ, rau muống chẻ, chanh ớt', TRUE, TRUE, 1, 1),

(3, 'Bánh Pía Sóc Trăng', 'Banh Pia', 'banh-pia-soc-trang', 'banh_pia',
 'Bánh ngọt ngàn lớp vỏ mỏng tang bao bọc nhân sầu riêng, đậu xanh và trứng muối.',
 'Bánh pía Vũng Thơm là biểu tượng ngọt ngào của Sóc Trăng. Lớp da bánh gồm nhiều lớp mỏng xếp chồng có thể bóc từng lớp, nhân bên trong dẻo thơm ngào ngạt mùi sầu riêng nguyên chất kết hợp trứng muối béo ngậy.',
 'Ngọt thanh, dẻo bùi, thơm nức sầu riêng hòa quyện vị mằn mặn béo ngậy của trứng muối',
 'Nhào bột nước và bột dầu để tạo ngàn lớp vỏ. Xào nhân đậu xanh nhuyễn với đường cát và sầu riêng tươi, cuộn lòng đỏ trứng vịt muối. Bọc vỏ, ấn mộc đỏ rồi nướng vàng.',
 'Theo chân người Minh Hương di cư sang phương Nam từ thế kỷ 17, dừng chân tại làng Vũng Thơm (xã Phú Tâm, huyện Châu Thành, Sóc Trăng).',
 'Món quà biếu nghĩa tình trong các dịp Tết Trung Thu và lễ hội Ooc Om Boc truyền thống.',
 '60.000 - 120.000 VNĐ / cây (4 cái)', 'Thưởng thức cùng trà nóng sen Đồng Tháp hoặc trà lài', FALSE, TRUE, 6, 1),

(4, 'Bún Mắm Miền Tây', 'Bun Mam', 'bun-mam-mien-tay', 'bun_mam',
 'Tô bún đậm đà phong vị sông nước với mắm cá linh, cá sặc, hải sản tươi và rau đắng.',
 'Bún mắm là đỉnh cao hội tụ của sản vật miền Tây: tôm sú, mực tươi, chả cá, cá lóc, thịt heo quay hòa quyện trong nồi nước lèo nấu từ cốt mắm cá sặc và cá linh Châu Đốc trứ danh.',
 'Đậm đà hương mắm sông Cửu Long, ngọt tự nhiên từ xương và hải sản, the cay ớt hiểm',
 'Nấu rã mắm cá linh cá sặc rồi lọc bỏ xương lấy nước cốt. Phi thơm sả băm ớt, đổ nước hầm xương vào, đun sôi rồi thả cà tím, cá lóc, tôm sú, mực tươi.',
 'Bắt nguồn từ Campuchia với mắm prohok, khi sang miền Tây được cư dân địa phương nấu bằng mắm cá linh mùa nước nổi tạo nên hương vị đặc trưng.',
 'Phản ánh lối sống hào sảng, phóng khoáng gắn liền với hệ sinh thái sông nước Cửu Long.',
 '40.000 - 65.000 VNĐ / tô', 'Kèm đĩa rau hơn 10 loại: rau đắng, bông súng, kèo nèo, bắp chuối', FALSE, TRUE, 1, 4),

(5, 'Lẩu Mắm Cần Thơ', 'Lau Mam', 'lau-mam-can-tho', 'lau_mam',
 'Nồi lẩu thơm nức quy tụ hàng chục loại rau đồng nội và cá sông tươi ngon.',
 'Được mệnh danh là bản hòa tấu ẩm thực ĐBSCL, lẩu mắm Cần Thơ quyến rũ thực khách bởi hương vị mắm cá linh ngạt ngào, kết hợp cá basa, cá lóc, ốc bươu, thịt ba rọi và hơn 20 loại rau dại miệt vườn.',
 'Béo ngọt, mặn mà đằm thắm, cay thơm mùi sả ớt, thanh mát từ các loại rau đồng',
 'Nấu rã mắm cá sặc và cá linh, lọc kỹ lấy nước. Cho sả băm, tỏi ớt xào thơm ba rọi, châm nước mắm và nước dừa tươi đun sôi. Khi ăn nhúng cá, tôm, mực, cà tím và rau.',
 'Gắn liền với lịch sử khai hoang mở cõi Nam Bộ từ thế kỷ 18, khi nguồn cá tôm mùa lũ dồi dào cần được ủ mắm bảo quản quanh năm.',
 'Biểu trưng của sự sum vầy gia đình trong những chiều mưa miền Tây sông nước.',
 '180.000 - 350.000 VNĐ / nồi', 'Ăn kèm bún tươi và hơn 20 loại rau đồng: điên điển, so đũa, rau nhút, kèo nèo', FALSE, TRUE, 4, 4),

(6, 'Bánh Xèo Miền Tây', 'Banh Xeo', 'banh-xeo-mien-tay', 'banh_xeo_mientay',
 'Bánh xèo khổng lồ giòn rụm với nhân củ hủ dừa, tép bạc, thịt ba chỉ và đậu xanh.',
 'Khác biệt với bánh xèo miền Trung nhỏ và dày, bánh xèo miền Tây được đổ trên chảo lớn gang to, viền bánh mỏng tang vàng ruộm giòn tan, thơm lừng nước cốt dừa và tinh bột nghệ.',
 'Giòn tan rụm vỏ, bùi ngọt củ hủ dừa, béo ngậy nước cốt dừa, thanh mát rau rừng',
 'Bột gạo xay pha nước cốt dừa, bột nghệ, hành lá. Đổ vá bột tráng mỏng quanh chảo thật to xèo một tiếng vang, rải nhân tôm tép, thịt ba chỉ, giá đỗ, củ hủ dừa rồi đậy nắp.',
 'Xuất hiện từ thời khẩn hoang, cái tên "bánh xèo" xuất phát từ âm thanh reo vui tai khi vá bột gạo tiếp xúc với mặt chảo mỡ đang sôi rực.',
 'Món ăn kết nối cộng đồng, thường được làm trong những dịp giỗ chạp, ngày mùa gặt hái.',
 '35.000 - 70.000 VNĐ / cái', 'Cuốn bánh tráng cùng lá cách, cải bẹ xanh, đọt xoài, chấm mắm tỏi ớt', FALSE, TRUE, 2, 10),

(7, 'Bánh Tét Trà Cuôn Trà Vinh', 'Num Tet Tra Cuon', 'banh-tet-tra-cuon-tra-vinh', 'banh_tet_tra_cuon',
 'Đòn bánh tét trứ danh màu xanh lá ngót, nếp dẻo thơm nhân trứng muối, thịt mỡ và đậu xanh.',
 'Bánh tét Trà Cuôn xuất xứ từ ấp Trà Cuôn, xã Kim Hòa, huyện Cầu Ngang, Trà Vinh. Nếp được trộn nước cốt lá ngót hoặc lá dứa tạo màu xanh lục tuyệt mỹ, nhân bánh gồm đậu xanh đãi vỏ, thịt ba rọi ướp gia vị đậm đà và lòng đỏ trứng vịt muối.',
 'Dẻo quánh hạt nếp, bùi béo đậu xanh, ngậy béo thịt mỡ và mằn mặn trứng muối',
 'Gạo nếp sáp ngâm nước lá rau ngót. Đậu xanh nấu chín tán nhuyễn. Gói chặt tay bằng lá chuối xiêm, buộc lạt tre đều đặn rồi nấu củi liên tục 8-10 tiếng.',
 'Do bà Thạch Thị Mới (người Khmer) cùng các nghệ nhân làng Trà Cuôn sáng tạo nên từ đầu những năm 1970.',
 'Món bánh thiêng liêng trên bàn thờ gia tiên ngày Tết Cổ truyền và lễ hội Sen Dolta của người Khmer.',
 '80.000 - 140.000 VNĐ / đòn (1kg)', 'Cắt khoanh ăn kèm dưa kiệu, tôm khô, dưa cải chua', TRUE, TRUE, 2, 2),

(8, 'Hủ Tiếu Sa Đéc Đồng Tháp', 'Hu Tieu Sa Dec', 'hu-tieu-sa-dec', 'hu_tieu_sa_dec',
 'Sợi hủ tiếu bột gạo Sa Đéc dai mềm tự nhiên cùng nước sốt trộn chua ngọt đậm vị.',
 'Sa Đéc là thủ phủ làng nghề bột gạo hơn 100 năm tuổi. Sợi hủ tiếu Sa Đéc có màu trắng sữa, dai mềm không bở nát. Món hủ tiếu khô Sa Đéc được chan nước sốt chua ngọt gia truyền sánh đỏ, rắc tỏi phi vàng thơm nức.',
 'Dai mềm sợi bánh, nước dùng ngọt thanh tủy xương và mực nướng, sốt trộn đậm đà',
 'Trụng bánh hủ tiếu tươi Sa Đéc, xóc mỡ tỏi. Xếp tôm luộc, thịt nạc, gan, tim heo, rưới sốt tương chua ngọt đặc sánh. Kèm chén súp hầm xương sườn ngọt lịm.',
 'Phát triển mạnh mẽ từ bến cảng thương mại Sa Đéc thế kỷ 19, tiếp thu kỹ thuật làm bột gạo tinh khiết của cư dân ven sông Tiền.',
 'Di sản làng nghề truyền thống quốc gia, niềm tự hào ẩm thực của người dân đất Sen Hồng.',
 '35.000 - 55.000 VNĐ / tô', 'Ăn kèm hẹ tươi, cần tàu, xà lách và chén tương ớt chua ngọt', FALSE, TRUE, 1, 5),

(9, 'Hủ Tiếu Mỹ Tho Tiền Giang', 'Hu Tieu My Tho', 'hu-tieu-my-tho', 'hu_tieu_my_tho',
 'Sợi hủ tiếu trong veo giòn dai kết hợp nước lèo nấu từ tôm khô và khô mực nướng.',
 'Hủ tiếu Mỹ Tho nổi tiếng nhờ sợi hủ tiếu gò Cát trứ danh - sợi nhỏ, trong và có độ dai giòn tự nhiên đặc biệt. Nước lèo ninh kỹ từ xương ống, tôm khô biển và khô mực nướng thơm lừng.',
 'Sợi giòn dai đặc trưng, nước lèo trong veo ngọt đậm vị hải sản khô sông nước',
 'Trụng nhanh sợi bánh hủ tiếu khô qua nước sôi. Cho vào tô cùng xá xíu, tôm sú, thịt băm, bao tử heo, chan nước dùng trong vắt sôi sùng sục, rắc tóp mỡ giòn.',
 'Ra đời từ những năm 1960 tại đô thị cổ Mỹ Tho - một trong những thương cảng sầm uất đầu tiên của miền Nam.',
 'Top món ăn châu Á được vinh danh quốc tế, đại diện sáng giá cho ẩm thực Tiền Giang.',
 '40.000 - 60.000 VNĐ / tô', 'Dùng kèm giá sống, chanh ớt băm ngâm giấm', FALSE, FALSE, 1, 6),

(10, 'Cơm Tấm Long Xuyên An Giang', 'Com Tam Long Xuyen', 'com-tam-long-xuyen', 'com_tam_long_xuyen',
 'Đĩa cơm tấm hạt nhuyễn phủ đều thịt nướng khìa xắt sợi mỏng, bì và trứng kho thái hạt lựu.',
 'Cơm tấm Long Xuyên độc nhất vô nhị bởi hạt tấm nhuyễn mịn như hạt cát, thịt sườn được thái sợi nhỏ trải đều khắp mặt đĩa cơm thay vì để nguyên miếng to như cơm tấm Sài Gòn, điểm xuyết trứng kho xắt mỏng.',
 'Hạt cơm dẻo mịn bùi bùi, thịt khìa thơm mềm ngấm vị, mỡ hành béo ngậy, nước mắm kẹo',
 'Gạo tấm nhuyễn nấu bằng nồi gang giữ hơi. Thịt nạc dăm ướp mật ong ngũ vị đem nướng rồi xắt sợi mảnh. Trứng vịt kho rục xắt lát mỏng. Chan mỡ hành lá.',
 'Sáng tạo độc đáo của người dân Long Xuyên nhằm giúp đĩa cơm tấm ngấm đều gia vị và nước mắm trong từng muỗng cơm.',
 'Bữa sáng thân thuộc và là nét văn hóa ẩm thực bình dân bất hủ của người dân xứ An Giang.',
 '25.000 - 45.000 VNĐ / đĩa', 'Chan nước mắm ớt chua ngọt đặc sệt kẹo, kèm dưa leo và củ cải ngâm chua', FALSE, TRUE, 2, 3),

(11, 'Bánh Tằm Bì Bạc Liêu', 'Banh Tam Bi', 'banh-tam-bi-bac-lieu', 'banh_tam_bi',
 'Sợi bánh tằm se tay to mềm kết hợp bì thăn heo giòn bùi, mỡ hành và chan ngập nước cốt dừa.',
 'Món ăn lạ miệng nhưng gây nghiện tột bậc của vùng Bạc Liêu: sợi bánh làm từ bột gạo dẻo mềm như con tằm, ăn cùng bì heo trộn thính gạo thơm phức, rau thơm, chan nước mắm giấm ớt và nước cốt dừa thắng béo ngậy.',
 'Vị béo ngậy nước cốt dừa hòa cùng vị chua cay mặn ngọt nước mắm và sợi bánh tằm dai mềm',
 'Xay bột gạo khuấy chín tới rồi se tay từng sợi bánh đem hấp. Trộn thính nếp với da heo thái chỉ và thịt nạc chiên. Nấu nước cốt dừa béo có chút muối bột bắp sánh mịn.',
 'Gắn liền với các khu chợ cổ Bạc Liêu, nơi giao thoa của hương vị ngọt ngào phương Nam và kỹ thuật làm bún sợi tinh tế.',
 'Biểu trưng cho phong cách ẩm thực "vừa mặn vừa béo ngọt" độc đáo không nơi nào có.',
 '30.000 - 45.000 VNĐ / đĩa', 'Ăn kèm dưa leo băm, rau thơm, giá đỗ và ớt hiểm xay', FALSE, FALSE, 2, 8),

(12, 'Bún Kèn Kiên Giang', 'Num Ken', 'bun-ken-kien-giang', 'bun_ken',
 'Bún chan nước cốt cá biển giã nhuyễn xào bột cà ri và sả ớt, đậm đà ngậy béo.',
 'Bún kèn (từ tiếng Khmer "Kèn" chỉ các món nấu có nước cốt dừa và bột nghệ vàng ươm) là đặc sản nức tiếng tại Hà Tiên và Phú Quốc. Thịt cá nhồng hoặc cá ngân được luộc, giã tơi như chà bông rồi xào ngào ngạt hương cà ri.',
 'Vàng ươm bắt mắt, thơm lừng cà ri sả ớt, béo ngậy cốt dừa, ngọt đậm thịt cá biển',
 'Cá biển luộc gỡ xương, giã tơi xốp. Phi sả ớt nghệ tỏi xào thịt cá cho săn thơm. Đổ nước luộc cá và nước cốt dừa nấu sánh sệt màu vàng óng ánh.',
 'Món ăn dân gian lâu đời của đồng bào Khmer vùng duyên hải Kiên Giang, sau đó du nhập vào cộng đồng cư dân ven biển.',
 'Món ăn sáng tinh hoa của vùng đất Thập Vịnh Cảnh Hà Tiên và đảo ngọc Phú Quốc.',
 '30.000 - 50.000 VNĐ / tô', 'Ăn kèm đu đủ xanh bào sợi giòn, rau răm băm, bắp chuối và giá', TRUE, TRUE, 1, 7),

(13, 'Cốm Dẹp Khmer (Om Bok)', 'Om Bok', 'com-dep-khmer-om-bok', 'com_dep_khmer',
 'Lúa nếp non giã dẹp trộn dừa nạo và đường thốt nốt thơm lừng ngày hội Ok Om Bok.',
 'Cốm dẹp là hạt ngọc thiêng liêng trong văn hóa Khmer Nam Bộ. Khi lúa nếp vừa chín tới ngậm sữa, người dân gặt về rang vừa chín trong nồi đất rồi cho vào cối bồng giã đều tay để tróc vỏ trấu, sau đó trộn với dừa rám nạo sợi và nước đường thốt nốt.',
 'Dẻo dai thơm lừng mùi lúa mới, ngọt thanh đường thốt nốt, béo bùi dừa sợi',
 'Rang nếp non trong nồi đất bằng than củi. Giã cối đôi nhịp nhàng khi nếp còn nóng. Sàng sẩy sạch trấu. Rưới nước dừa đường thốt nốt ủ mềm rồi rắc dừa nạo sợi.',
 'Nghi thức dâng cúng thần Mặt Trăng trong lễ hội Ok Om Bok (rằm tháng 10 Âm lịch) tạ ơn trời đất cho mùa màng bội thu.',
 'Linh hồn ẩm thực tâm linh và văn hóa truyền thống bất biến của đồng bào Khmer Sóc Trăng - Trà Vinh.',
 '40.000 - 80.000 VNĐ / gói (500g)', 'Bốc tay từng nhúm nhỏ thưởng thức để cảm nhận trọn vẹn vị dẻo ngọt mùa trăng', TRUE, TRUE, 3, 2),

(14, 'Canh Chua Cá Linh Bông Điên Điển', 'Samlar Machu Trai Linh', 'canh-chua-ca-linh-bong-dien-dien', 'canh_chua_ca_linh',
 'Hương vị mùa nước nổi với cá linh non mềm ngọt xương và sắc vàng rực bông điên điển.',
 'Mỗi mùa nước nổi (tháng 9-11), con nước đỏ phù sa mang theo đàn cá linh non béo ngậy từ thượng nguồn Mê Kông về. Nấu nồi canh chua với me dốt, bông điên điển vàng tươi giòn ngọt, ngò gai và ớt đỏ cắt lát tạo nên bức tranh thiên nhiên tuyệt mỹ.',
 'Chua thanh dịu mát, ngọt mềm béo ngậy thịt cá linh ngậm sữa, giòn giòn bông điên điển',
 'Nấu nước sôi dầm me vắt lấy vị chua. Nêm đường phèn, nước mắm ngon. Thả cá linh non vào vừa chín tới, tắt bếp trút ngay bông điên điển vàng và rau om, ngò gai.',
 'Gắn liền với mùa lũ tràn đồng - món quà thiên nhiên ban tặng cho cư dân Đồng Tháp Mười và Tứ Giác Long Xuyên.',
 'Biểu tượng kinh điển của ẩm thực mùa nước nổi ĐBSCL.',
 '80.000 - 150.000 VNĐ / bát lớn', 'Dùng cùng cơm trắng nóng hổi và chén nước mắm nhĩ dầm ớt hiểm', FALSE, TRUE, 4, 5),

(15, 'Cá Lóc Nướng Trui Rơm', 'Trei Dot Rom', 'ca-loc-nuong-trui-rom', 'ca_loc_nuong_trui',
 'Cá lóc đồng tươi nguyên con xiên que tre vùi rơm khô nướng cháy đen thơm lừng.',
 'Cá lóc vừa bắt dưới mương lên không đánh vảy, không mổ bụng, dùng thanh tre tươi xiên từ miệng đến đuôi rồi cắm thẳng đứng xuống đất, phủ đầy rơm khô đốt lửa cháy ngùn ngụt. Khi tro tàn, cạo sạch lớp vảy cháy để lộ thớ thịt trắng phau nghi ngút khói.',
 'Thơm lừng mùi khói rơm đồng, ngọt thanh tự nhiên của thịt cá tươi, béo ngậy ruột cá',
 'Xiên cá cắm đất, chất ụ rơm kín cá và đốt rơm từ trên xuống. Khi rơm cháy hết, ủ thêm 5 phút. Cạo sạch vảy đen, rạch sống lưng rưới mỡ hành đậu phộng.',
 'Ra đời từ những ngày đầu người đi khai hoang phương Nam dừng chân bên bờ kinh, đồng lúa.',
 'Hiện thân cho tính cách hào sảng, phóng khoáng, hòa mình với thiên nhiên hoang dã Nam Bộ.',
 '120.000 - 200.000 VNĐ / con', 'Cuốn bánh tráng với rau đắng, chuối chát, khế chua, chấm mắm me hoặc muối ớt hột', FALSE, TRUE, 5, 5),

(16, 'Bánh Bò Thốt Nốt An Giang', 'Num Krouch Thnot', 'banh-bo-thot-not-an-giang', 'banh_bo_thot_not',
 'Bánh bò vàng óng ánh rễ tre tơi xốp thơm ngát hương đường thốt nốt Bảy Núi.',
 'Bánh bò thốt nốt là đặc sản ngọt ngào của người Chăm và Khmer tại Châu Đốc, Tri Tôn. Bánh có màu vàng sẫm óng ả nhờ đường thốt nốt nguyên chất, ruột bánh nở bung các sợi rễ tre xốp mềm, mặt bánh rắc dừa nạo bùi béo.',
 'Ngọt thanh không khé cổ, thoang thoảng hương thơm đặc trưng của cây thốt nốt, béo nhẹ dừa',
 'Ủ bột gạo lên men cơm rượu tự nhiên. Nấu tan đường thốt nốt với nước cốt dừa rồi trộn vào bột. Đổ khuôn hấp cách thủy hoặc nướng lá chuối.',
 'Tận dụng nguồn mật hoa thốt nốt trù phú của vùng Thất Sơn Bảy Núi An Giang.',
 'Món quà quê bình dị nhưng gắn kết tinh hoa nông nghiệp vùng bán sơn địa An Giang.',
 '30.000 - 50.000 VNĐ / ổ bánh', 'Ăn trực tiếp khi còn ấm hoặc chấm thêm nước cốt dừa nấu mè rang', TRUE, TRUE, 6, 3),

(17, 'Chè Thốt Nốt An Giang', 'Bang-aem Thnot', 'che-thot-not-an-giang', 'che_thot_not',
 'Món tráng miệng thanh mát với múi thốt nốt mềm dẻo trong veo ngập trong nước cốt đường thơm.',
 'Cùi thốt nốt mềm dẻo như thạch dừa nhưng thơm và thanh hơn, được gọt tỉ mỉ rồi ngâm vào nước cốt dừa béo và đường thốt nốt nấu lá dứa thơm mát, ăn cùng đá bào giải nhiệt mùa hè oi ả.',
 'Mát lạnh ngọt lành, giòn sần sật cùi thốt nốt non, béo thơm nước cốt dừa',
 'Cùi thốt nốt tươi gọt sạch màng, xắt miếng vừa ăn. Nấu đường thốt nốt với lá dứa cho sánh thơm. Hòa nước cốt dừa béo ngậy chan lên chén chè đầy ắp đá bào.',
 'Được sáng tạo bởi cộng đồng người Khmer vùng Bảy Núi từ nguồn cây thốt nốt bản địa.',
 'Món ăn giải nhiệt trứ danh níu chân mọi du khách khi ghé thăm miền biên viễn An Giang.',
 '20.000 - 35.000 VNĐ / ly', 'Dùng lạnh với đá bào nhuyễn', TRUE, FALSE, 6, 3),

(18, 'Gỏi Sầu Đâu Khô Cá Sặc', 'Nhoam Sdao', 'goi-sau-dau-kho-ca-sac', 'goi_sau_dau',
 'Món gỏi vị đắng hậu ngọt của lá sầu đâu non trộn cùng khô cá sặc rần nướng xé nhỏ.',
 'Cây sầu đâu mọc hoang dã nhiều ở vùng biên giới An Giang. Đọt non và hoa sầu đâu có vị đắng gắt ban đầu nhưng để lại vị ngọt hậu sâu lắng, được trộn cùng khô cá sặc rần nướng thơm phức xé sợi, dưa leo băm và nước mắm me chua cay.',
 'Tiền đắng hậu ngọt, mằn mặn khô cá nướng, chua cay nồng nàn nước mắm me',
 'Trần sơ đọt sầu đâu qua nước sôi để giảm bớt độ đắng. Khô cá sặc nướng than hoa vàng xé nhỏ. Trộn đều cùng dưa leo băm sợi, thịt ba rọi luộc và rưới sốt mắm me sánh kẹo.',
 'Bắt nguồn từ món gỏi Nhoam Sdao của người Khmer Campuchia du nhập vào miền Tây Nam Bộ.',
 'Minh chứng cho triết lý ẩm thực cân bằng âm dương và bài thuốc dân gian hỗ trợ sức khỏe.',
 '60.000 - 100.000 VNĐ / đĩa', 'Chấm nước mắm me chua ngọt cay xé lưỡi, ăn cùng cơm hoặc làm món nhắm', TRUE, TRUE, 2, 3),

(19, 'Chả Lụa Miền Tây', 'Gio Lua Mien Tay', 'cha-lua-mien-tay', 'cha_lua_hai_hau',
 'Đòn chả lụa thịt heo nóng giòn ngọt thịt gói lá chuối tiêu truyền thống.',
 'Đòn chả lụa miền Tây dẻo dai tự nhiên nhờ thịt heo tươi mới mổ còn ấm nóng giã nhuyễn, nêm nước mắm nhĩ ngon và tiêu sọ đập giập, gói chặt bằng nhiều lớp lá chuối tươi rồi luộc chín thơm ngát.',
 'Dai giòn tự nhiên không hàn the, ngọt đậm thịt nạc tươi, the cay hạt tiêu sọ',
 'Thịt nạc đùi heo tươi quết nhuyễn cùng mỡ phần thái hạt lựu, nêm nước mắm cốt và tiêu sọ. Gói kín trong lá chuối và luộc đều lửa.',
 'Món ăn truyền thống trong mâm cỗ giỗ chạp và cưới hỏi phương Nam qua nhiều thế kỷ.',
 'Gắn liền với ngày đoàn tụ gia đình dịp Tết Nguyên Đán.',
 '150.000 - 220.000 VNĐ / kg', 'Cắt lát chấm muối tiêu chanh hoặc kẹp bánh mì, bánh ướt', FALSE, FALSE, 2, 13),

(20, 'Cháo Cá Lóc Rau Đắng', 'Chao Ca Loc Rau Dang', 'chao-ca-loc-rau-dang', 'chao_ca_loc_rau_dang',
 'Tô cháo hoa gạo rang thơm lừng, thịt cá lóc đồng ngọt thanh cùng rổ rau đắng đất mơn mởn.',
 'Gạo tẻ thơm được rang vàng trước khi nấu cháo hoa bung xốp. Cá lóc đồng béo tròn luộc chín gỡ từng thớ thịt trắng ngần ướp hành tiêu xào săn. Khi ăn, gắp nhúm rau đắng đất tươi rói vào đáy tô rồi múc cháo sôi sùng sục chan lên.',
 'Ngọt thanh cháo hoa, béo thơm thịt cá lóc, vị đắng thanh tao làm bừng tỉnh vị giác của rau đắng đất',
 'Rang gạo vàng thơm rồi ninh nhừ. Cá lóc làm sạch luộc lấy nước hầm cháo, thịt ướp tiêu củ hành tím phi xào thơm. Cho rau đắng đất vào tô, múc cháo nóng phủ lên, rắc tiêu gừng thái sợi.',
 'Đặc sản mộc mạc của vùng đất trũng phù sa sông Hậu, nơi rau đắng đất mọc hoang xanh tốt sau mỗi cơn mưa.',
 'Món ăn dưỡng sinh giải cảm, đượm nghĩa tình hiếu đễ của con người Nam Bộ.',
 '30.000 - 50.000 VNĐ / tô', 'Ăn nóng bốc khói cùng chén nước mắm nhĩ ớt hiểm cay nồng', FALSE, FALSE, 1, 12),

(21, 'Bánh Ít Trần Miền Tây', 'Num Bort Chenh', 'banh-it-tran-mien-tay', 'banh_it_tran',
 'Viên bánh nếp trắng mềm mịn nhân tôm thịt mộc nhĩ phủ mỡ hành béo ngậy.',
 'Khác với bánh ít lá gai gói ngọt, bánh ít trần là món mặn làm từ bột nếp dẻo quánh, bao lấy nhân tôm khô băm, thịt nạc và đậu xanh bùi béo. Từng viên bánh tròn trịa được luộc chín trong veo, rưới mỡ hành lá xanh mướt và vụn tôm chấy.',
 'Dẻo dính đầu lưỡi, bùi béo đậu xanh, đậm đà nhân tôm thịt, mỡ hành ngậy béo',
 'Nhào bột nếp mịn dai. Xào chín nhân gồm thịt heo xay, tôm khô, củ sắn và đậu xanh. Vo tròn bột bọc kín nhân đem luộc chín nổi trên mặt nước. Vớt ra thoa mỡ hành.',
 'Biến thể mộc mạc từ bánh ít truyền thống, thịnh hành khắp các chợ làng quê sông nước.',
 'Món ăn xế chiều ấm áp quen thuộc của tuổi thơ bao thế hệ người miền Tây.',
 '20.000 - 35.000 VNĐ / đĩa', 'Chấm nước mắm chua ngọt pha loãng rắc cà rốt củ cải sợi', FALSE, FALSE, 2, 11),

(22, 'Vịt Nấu Chao Cần Thơ', 'Vit Nau Chao Can Tho', 'vit-nau-chao-can-tho', 'vit_nau_chao',
 'Món lẩu trứ danh Tây Đô với thịt vịt xiêm ngậy béo hầm cùng chao đỏ và khoai môn dẻo bùi.',
 'Vịt nấu chao Cần Thơ từng lọt top 100 món ăn đặc sản tiêu biểu Việt Nam. Thịt vịt đồng chắc thịt được khử mùi gừng rượu kỹ lưỡng, ướp đẫm chao trắng chao đỏ rồi xào săn, ninh cùng khoai môn sáp bở bùi và nước dừa xiêm thanh ngọt.',
 'Béo ngậy hương chao lên men, bùi bở khoai môn, ngọt đậm thịt vịt, cay ấm gừng ớt',
 'Ướp thịt vịt xiêm chặt miếng với chao đỏ, chao trắng, đường, tỏi ớt. Phi thơm xào săn thịt vịt, đổ nước dừa tươi hầm mềm. Thêm khoai môn chiên sơ vào nấu chín bùi.',
 'Xuất phát từ hẻm 1 đường Lý Tự Trọng (Cần Thơ) từ những năm cuối thập niên 80, nay lan tỏa thành biểu tượng ẩm thực Tây Đô.',
 'Món ăn giao lưu bạn bè, sum họp ấm cúng của người dân sông nước sau ngày dài lao động.',
 '150.000 - 280.000 VNĐ / nồi', 'Nhúng rau muống đồng, cải xanh và chấm nước sốt chao pha ớt đường chanh', FALSE, TRUE, 4, 4),

(23, 'Cá Kho Tộ Miền Tây', 'Trei Kho To', 'ca-kho-to-mien-tay', 'kho_qua_ca_chao',
 'Khúc cá lóc cá hú kho trong tộ đất sánh nâu cánh gián thơm lừng nước màu dừa.',
 'Niêu cá kho tộ đất đun liu riu củi lửa là ký ức khó phai trong mỗi bữa cơm miền Tây. Từng khúc cá săn chắc, thấm đẫm nước màu dừa Bến Tre nâu óng ả, hạt tiêu sọ cay nồng hòa cùng tóp mỡ béo ngậy giòn tan.',
 'Mặn mòi đậm vị, ngọt béo nước dừa xiêm, cay nồng ớt hiểm và hạt tiêu, thơm mùi khói bếp',
 'Ướp cá với nước mắm ngon, đường cát, nước màu dừa, hành tỏi ớt băm. Xếp vào tộ đất, đun lửa lớn sôi rồi hạ lửa liu riu cho nước kho sánh kẹo lại như mật ong, thả tóp mỡ.',
 'Gắn với phong tục nấu nướng bằng tộ đất nung truyền thống của người dân Nam Bộ.',
 'Hạt nhân của mâm cơm gia đình truyền thống bên cạnh bát canh chua mùa nước.',
 '60.000 - 120.000 VNĐ / tộ', 'Ăn cùng cơm nóng hổi, quẹt đọt nhãn lồng luộc hoặc dưa leo giòn rụm', FALSE, FALSE, 5, 10),

(24, 'Mắm Ba Khía Rạch Gốc Cà Mau', 'Kdam Prohok Rach Goc', 'mam-ba-khia-rach-goc-ca-mau', 'mam_ba_khia',
 'Ba khía muối từ rừng đước Rạch Gốc trộn chanh tỏi ớt đường giòn rụm thơm lừng.',
 'Con ba khía sống nơi chân rừng ngập mặn ăn trái mắm đen rụng nên gạch son đầy ắp. Muối ba khía Rạch Gốc chuẩn vị phải giữ được độ tươi giòn, đem xé yếm trộn với tỏi đập giập, ớt chỉ thiên cay xé, đường cát vàng và vắt đẫm nước cốt chanh.',
 'Mặn mòi vị biển rừng ngập mặn, cay nồng xé lưỡi tỏi ớt, chua ngọt hài hòa và giòn tan',
 'Ba khía rửa sạch ngâm nước muối hột đúng độ mặn trong lu sành. Sau 5-7 ngày muối chín, vớt ra tách yếm xé nhỏ, bóp đều với đường, chanh, tỏi ớt và khế chua.',
 'Tập quán ẩm thực lâu đời của người đi rừng đước U Minh và mũi Cà Mau qua bao thế hệ.',
 'Di sản văn hóa phi vật thể quốc gia, món ăn biểu tượng cho sự kiên cường của vùng Đất Mũi.',
 '70.000 - 130.000 VNĐ / hũ (500g)', 'Ăn cùng cơm nguội dẻo hoặc gỏi đu đủ xanh giòn tan', TRUE, TRUE, 2, 9),

(25, 'Chuối Nếp Nướng Nước Cốt Dừa', 'Chek Ang Num', 'chuoi-nep-nuong-nuoc-cot-dua', 'chuoi_nep_nuong',
 'Trái chuối xiêm ngọt lịm bọc xôi nếp dẻo thơm nướng trên than hồng rưới đẫm cốt dừa béo ngậy.',
 'Chuối xiêm vừa chín tới được bọc lớp xôi nếp xào nước cốt dừa, quấn bên ngoài lớp lá chuối tươi rồi nướng trên bếp than hồng. Vỏ nếp bên ngoài cháy giòn vàng ruộm, bên trong dẻo mềm, ruột chuối chín ngọt lịm, chan nước cốt dừa béo ngậy rắc mè rang.',
 'Giòn tan vỏ nếp xém lửa, dẻo ngọt ruột chuối chín, béo bùi nước cốt dừa và thơm lừng mè rang',
 'Nấu xôi nếp với nước cốt dừa. Ép dẹp xôi bọc quanh trái chuối xiêm chín. Quấn lá chuối nướng lửa than vừa phải cho vàng giòn đều. Cắt khúc chan cốt dừa bột báng.',
 'Món quà ăn vặt dân dã đường phố miền Tây từng được đài CNN bình chọn là một trong những món tráng miệng ngon nhất thế giới.',
 'Đại diện cho sự sáng tạo tài tình của người phụ nữ Nam Bộ từ những nguyên liệu miệt vườn sẵn có.',
 '15.000 - 25.000 VNĐ / phần', 'Ăn nóng hổi rưới nước cốt dừa béo rắc hạt mè rang vàng thơm', FALSE, TRUE, 6, 11)
ON CONFLICT (id) DO NOTHING;

-- 6. INGREDIENTS MẪU
INSERT INTO ingredients (id, name, type, description) VALUES
(1, 'Mắm bò hóc (Prohok)', 'Gia vị mắm', 'Mắm cá lên men truyền thống của người Khmer Nam Bộ'),
(2, 'Củ ngải bún', 'Gia vị thảo mộc', 'Gia vị đặc trưng tạo mùi thơm thanh mát cho bún nước lèo'),
(3, 'Cá lóc đồng', 'Thủy hải sản', 'Cá nước ngọt tự nhiên săn chắc thơm ngọt'),
(4, 'Sầu riêng Ri6', 'Trái cây', 'Sầu riêng cơm vàng hạt lép thơm lừng vùng Chợ Lách Bến Tre'),
(5, 'Đường thốt nốt', 'Gia vị đường', 'Đường nấu từ mật hoa thốt nốt Bảy Núi An Giang'),
(6, 'Bông điên điển', 'Rau đồng', 'Loài hoa dại màu vàng rực rỡ đặc trưng mùa nước nổi'),
(7, 'Cá linh non', 'Thủy sản', 'Đặc sản cá béo ngậm sữa đầu mùa lũ Mê Kông'),
(8, 'Lá chuối tươi', 'Phụ liệu gói bánh', 'Lá chuối xiêm dày dai thơm ngát dùng gói bánh tét bánh cống'),
(9, 'Nước cốt dừa', 'Chất béo thực vật', 'Cốt dừa béo ngậy ép từ cơm dừa khô Bến Tre'),
(10, 'Cơm dẹp (Om Bok)', 'Nông sản', 'Nếp non giã dẹp dẻo bùi trong lễ Ok Om Bok')
ON CONFLICT (id) DO NOTHING;

-- 7. LIÊN KẾT FOOD_INGREDIENTS
INSERT INTO food_ingredients (food_id, ingredient_id, quantity, is_key_ingredient) VALUES
(2, 1, '100g', TRUE),
(2, 2, '50g', TRUE),
(2, 3, '1 con (600g)', TRUE),
(3, 4, '200g', TRUE),
(16, 5, '300g', TRUE),
(14, 6, '250g', TRUE),
(14, 7, '300g', TRUE),
(7, 8, '5 tàu lá', TRUE),
(11, 9, '200ml', TRUE),
(13, 10, '500g', TRUE)
ON CONFLICT (food_id, ingredient_id) DO NOTHING;

-- 8. AI MODELS REGISTRY
INSERT INTO ai_models (id, model_name, architecture, version, accuracy_top1, accuracy_top3, f1_score, file_path, is_active, parameters_count, size_mb, trained_epochs) VALUES
(1, 'MekongFood-MobileNetV3', 'MobileNetV3-Small', 'v1.0.0-mobilenetv3', 0.942, 0.985, 0.941, 'weights/mobilenetv3_mekong.pt', TRUE, 2540000, 9.8, 40),
(2, 'MekongFood-ResNet18', 'ResNet-18', 'v1.0.0-resnet18', 0.931, 0.978, 0.929, 'weights/resnet18_mekong.pt', FALSE, 11680000, 44.7, 40),
(3, 'MekongFood-EfficientNetB0', 'EfficientNet-B0', 'v1.0.0-efficientnet-b0', 0.951, 0.989, 0.950, 'weights/efficientnet_b0_mekong.pt', FALSE, 5290000, 20.5, 40)
ON CONFLICT (id) DO NOTHING;
