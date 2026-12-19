"""
MEKONG FOOD AI - Database Seeder & Initializer
Initializes database schema, seeds 25 authentic Mekong/Khmer dishes,
13 provinces, 6 categories, roles, admin & demo users, and default food assets.
"""

import os
import sys
import json

# Ensure backend root is on sys.path
CURRENT_DIR = os.path.dirname(os.path.abspath(__file__))
BACKEND_DIR = os.path.dirname(os.path.dirname(CURRENT_DIR))
if BACKEND_DIR not in sys.path:
    sys.path.insert(0, BACKEND_DIR)

from sqlalchemy import text
from sqlalchemy.orm import Session
from app.db.base import Base
from app.db.session import engine, SessionLocal
from app.models.models import (
    Role, User, Category, Province, Food, FoodImage,
    Ingredient, FoodIngredient, AIModel
)
from app.core.security import get_password_hash
from app.db.culinary_data import (
    FOOD_INGREDIENTS_SPEC,
    FOOD_METADATA_UPDATES,
    INGREDIENTS_CATALOG,
)
from PIL import Image, ImageDraw, ImageFont


BACKEND_DIR = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROJECT_ROOT = os.path.dirname(BACKEND_DIR)
FOODS_UPLOAD_DIR = os.path.join(BACKEND_DIR, "uploads", "foods")


def create_placeholder_food_image(food_slug: str, food_name: str) -> str:
    """Generates a pleasant representative thumbnail image for the food if not present."""
    os.makedirs(FOODS_UPLOAD_DIR, exist_ok=True)
    filename = f"{food_slug}.jpg"
    filepath = os.path.join(FOODS_UPLOAD_DIR, filename)

    if not os.path.exists(filepath):
        img = Image.new("RGB", (600, 400), color=(46, 125, 50)) # Mekong Green base
        draw = ImageDraw.Draw(img)
        # Background gradient effect / banner
        draw.rectangle([10, 10, 590, 390], fill=(253, 251, 247), outline=(230, 220, 200), width=4)
        draw.ellipse([150, 60, 450, 300], fill=(255, 243, 224), outline=(255, 152, 0), width=3)
        
        # Text
        try:
            draw.text((30, 330), f"MEKONG FOOD AI: {food_name}", fill=(46, 125, 50))
        except Exception:
            pass
        img.save(filepath, "JPEG", quality=90)

    return f"/uploads/foods/{filename}"


def init_db(db: Session = None):
    own_session = False
    if db is None:
        db = SessionLocal()
        own_session = True

    try:
        # Create all tables in DB engine
        Base.metadata.create_all(bind=engine)
        print("[DB Init] Tables verified / created.")

        # 1. Seed Roles
        if db.query(Role).count() == 0:
            admin_role = Role(id=1, name="admin", description="Quản trị viên toàn quyền hệ thống")
            user_role = Role(id=2, name="user", description="Người dùng ứng dụng di động")
            db.add_all([admin_role, user_role])
            db.commit()
            print("[DB Init] Seeded Roles.")

        # 2. Seed Users
        if db.query(User).count() == 0:
            admin_user = User(
                id=1,
                full_name="Quản Trị Viên Mekong Food",
                email="admin@mekongfood.ai",
                hashed_password=get_password_hash("Admin@123"),
                role_id=1,
                is_active=True
            )
            demo_user = User(
                id=2,
                full_name="Nguyễn Văn Nam",
                email="user@mekongfood.ai",
                hashed_password=get_password_hash("User@123"),
                role_id=2,
                is_active=True
            )
            db.add_all([admin_user, demo_user])
            db.commit()
            print("[DB Init] Seeded Admin & Demo Users.")

        # 3. Seed Categories
        if db.query(Category).count() == 0:
            categories_data = [
                Category(id=1, name="Món Bún & Nước Dùng", slug="mon-bun-nuoc-dung", icon="soup_kitchen", description="Các món bún nước lèo, bún mắm, bún kèn trứ danh"),
                Category(id=2, name="Bánh Dân Gian", slug="banh-dan-gian", icon="bakery_dining", description="Bánh cống, bánh xèo, bánh tằm bì, bánh ít trần đậm vị quê"),
                Category(id=3, name="Đặc Sản Khmer Nam Bộ", slug="dac-san-khmer", icon="temple_buddhist", description="Ẩm thực truyền thống và tâm linh của đồng bào Khmer"),
                Category(id=4, name="Món Lẩu & Canh Đồng", slug="mon-lau-canh-dong", icon="ramen_dining", description="Lẩu mắm, canh chua cá linh sông nước mùa nước nổi"),
                Category(id=5, name="Món Nướng & Dân Dã", slug="mon-nuong-dan-da", icon="outdoor_grill", description="Cá lóc nướng trui rơm, cá kho tộ đậm đà dân dã"),
                Category(id=6, name="Chè & Món Tráng Miệng", slug="che-trang-mieng", icon="icecream", description="Bánh pía, chè thốt nốt, chuối nếp nướng thơm béo")
            ]
            db.add_all(categories_data)
            db.commit()
            print("[DB Init] Seeded Categories.")

        # 4. Seed Provinces
        if db.query(Province).count() == 0:
            provinces_data = [
                Province(id=1, name="Sóc Trăng", slug="soc-trang", specialty_overview="Cái nôi văn hóa Khmer với bánh cống, bún nước lèo và bánh pía trứ danh"),
                Province(id=2, name="Trà Vinh", slug="tra-vinh", specialty_overview="Miền đất cổ thụ với bún nước lèo, bánh tét Trà Cuôn và cốm dẹp Om bok"),
                Province(id=3, name="An Giang", slug="an-giang", specialty_overview="Xứ sở thốt nốt Bảy Núi, bún cá Châu Đốc và gỏi sầu đâu cá sặc"),
                Province(id=4, name="Cần Thơ", slug="can-tho", specialty_overview="Tây Đô hoa lệ với lẩu mắm Ninh Kiều, vịt nấu chao và bánh cống"),
                Province(id=5, name="Đồng Tháp", slug="dong-thap", specialty_overview="Đất sen hồng với hủ tiếu Sa Đéc danh tiếng và cá lóc nướng trui"),
                Province(id=6, name="Tiền Giang", slug="tien-giang", specialty_overview="Cửa ngõ miền Tây với hủ tiếu Mỹ Tho gia truyền"),
                Province(id=7, name="Kiên Giang", slug="kien-giang", specialty_overview="Miền biển đảo với bún kèn Hà Tiên, nước mắm Phú Quốc"),
                Province(id=8, name="Bạc Liêu", slug="bac-lieu", specialty_overview="Xứ công tử Bạc Liêu với bánh tằm bì, bún xào nem nướng"),
                Province(id=9, name="Cà Mau", slug="ca-mau", specialty_overview="Cực Nam Tổ quốc với cua Năm Căn, mắm ba khía Rạch Gốc"),
                Province(id=10, name="Bến Tre", slug="ben-tre", specialty_overview="Xứ sở dừa với bánh xèo củ hủ dừa, cá kho tộ nước màu dừa"),
                Province(id=11, name="Vĩnh Long", slug="vinh-long", specialty_overview="Vương quốc trái cây với chuối nếp nướng, bánh ít trần"),
                Province(id=12, name="Hậu Giang", slug="hau-giang", specialty_overview="Đặc sản cháo cá lóc rau đắng, cá thát lát Ngã Bảy"),
                Province(id=13, name="Long An", slug="long-an", specialty_overview="Cửa ngõ ĐBSCL với chả lụa gia truyền, gạo nàng thơm")
            ]
            db.add_all(provinces_data)
            db.commit()
            print("[DB Init] Seeded 13 Provinces.")

        # 5. Seed Foods (25 Dishes)
        if db.query(Food).count() == 0:
            # Read from classes.json or embedded data
            classes_json_path = os.path.join(PROJECT_ROOT, "ai_training", "classes.json")
            classes_meta = []
            if os.path.exists(classes_json_path):
                with open(classes_json_path, "r", encoding="utf-8") as f:
                    classes_meta = json.load(f).get("classes", [])

            # Map province & category names to IDs
            cat_map = {c.name: c.id for c in db.query(Category).all()}
            prov_map = {p.name: p.id for p in db.query(Province).all()}

            # Rich culinary data for 25 dishes
            foods_specs = [
                {
                    "label": "banh_cong",
                    "name": "Bánh Cống Sóc Trăng", "khmer": "Nhum Cong", "slug": "banh-cong-soc-trang",
                    "category": "Bánh Dân Gian", "province": "Sóc Trăng",
                    "short": "Bánh chiên giòn rụm với đậu xanh, thịt băm và tôm tươi nguyên con.",
                    "desc": "Bánh cống là đặc sản nức tiếng của đồng bào Khmer và người Hoa tại Sóc Trăng. Bánh hình trụ sâu lòng như chiếc cóng đong dầu, giòn rụm bên ngoài, bùi béo bên trong nhờ đậu xanh và củ sắn xắt hạt lựu.",
                    "flavor": "Giòn rụm, béo bùi đậu xanh, ngọt thịt tôm tươi, chấm nước mắm gừng chua ngọt",
                    "cooking": "Pha bột gạo và bột đậu nành. Đổ lớp bột vào cóng, cho thịt heo băm xào củ sắn, đậu xanh hấp chín, phủ bột và đặt tôm lên. Nhúng ngập dầu sôi đến vàng giòn.",
                    "origin": "Xuất phát từ xã Đại Tâm, huyện Mỹ Xuyên, tỉnh Sóc Trăng - vùng đất lâu đời của người Khmer.",
                    "culture": "Biểu tượng hòa hợp ẩm thực Kinh - Khmer - Hoa ở Sóc Trăng.",
                    "price": "15.000 - 30.000 VNĐ / phần", "serving": "Kèm rau sống, cải xanh, đọt xoài, nước mắm chua ngọt",
                    "khmer_specialty": True, "featured": True
                },
                {
                    "label": "bun_nuoc_leo",
                    "name": "Bún Nước Lèo Sóc Trăng", "khmer": "Num Banh Chok", "slug": "bun-nuoc-leo-soc-trang",
                    "category": "Món Bún & Nước Dùng", "province": "Sóc Trăng",
                    "short": "Món bún trứ danh với nước lèo nấu từ mắm bò hóc (prohok) và ngải bún thanh tao.",
                    "desc": "Bún nước lèo là linh hồn ẩm thực miền Tây Nam Bộ. Nước dùng trong veo nhưng đậm đà nhờ sự kết hợp giữa mắm bò hóc, sả cây đập dập và củ ngải bún giã nhỏ khử mùi tanh.",
                    "flavor": "Thanh ngọt tự nhiên, thơm nồng ngải bún, đậm đà vị mắm đặc trưng nhưng không gắt",
                    "cooking": "Nấu rã mắm bò hóc lấy nước cốt. Hầm xương heo, cá lóc đồng luộc gỡ thịt, sả và củ ngải bún giã nhuyễn cho vào nồi nước dùng nấu lửa riu riu.",
                    "origin": "Gốc từ món Num Banh Chok của người Khmer, theo thời gian người Việt và Hoa thêm thịt heo quay, tép đất.",
                    "culture": "Đại diện tinh thần đoàn kết ba dân tộc anh em Kinh - Khmer - Hoa sống chan hòa bên dòng sông Hậu.",
                    "price": "30.000 - 50.000 VNĐ / tô", "serving": "Ăn nóng cùng bắp chuối bào, giá đỗ, rau muống chẻ, chanh ớt",
                    "khmer_specialty": True, "featured": True
                },
                {
                    "label": "banh_pia",
                    "name": "Bánh Pía Sóc Trăng", "khmer": "Banh Pia", "slug": "banh-pia-soc-trang",
                    "category": "Chè & Món Tráng Miệng", "province": "Sóc Trăng",
                    "short": "Bánh ngọt ngàn lớp vỏ mỏng tang bao bọc nhân sầu riêng, đậu xanh và trứng muối.",
                    "desc": "Bánh pía Vũng Thơm là biểu tượng ngọt ngào của Sóc Trăng. Lớp da bánh gồm nhiều lớp mỏng xếp chồng có thể bóc từng lớp, nhân bên trong dẻo thơm ngào ngạt mùi sầu riêng nguyên chất kết hợp trứng muối béo ngậy.",
                    "flavor": "Ngọt thanh, dẻo bùi, thơm nức sầu riêng hòa quyện vị mằn mặn béo ngậy của trứng muối",
                    "cooking": "Nhào bột nước và bột dầu để tạo ngàn lớp vỏ. Xào nhân đậu xanh nhuyễn với đường cát và sầu riêng tươi, cuộn lòng đỏ trứng vịt muối. Bọc vỏ, ấn mộc đỏ rồi nướng vàng.",
                    "origin": "Theo chân người Minh Hương di cư sang phương Nam từ thế kỷ 17 tại làng Vũng Thơm, Sóc Trăng.",
                    "culture": "Món quà biếu nghĩa tình trong các dịp Tết Trung Thu và lễ hội Ok Om Bok.",
                    "price": "60.000 - 120.000 VNĐ / cây (4 cái)", "serving": "Thưởng thức cùng trà nóng sen Đồng Tháp",
                    "khmer_specialty": False, "featured": True
                },
                {
                    "label": "bun_mam",
                    "name": "Bún Mắm Miền Tây", "khmer": "Bun Mam", "slug": "bun-mam-mien-tay",
                    "category": "Món Bún & Nước Dùng", "province": "Cần Thơ",
                    "short": "Tô bún đậm đà phong vị sông nước với mắm cá linh, cá sặc, hải sản tươi và rau đắng.",
                    "desc": "Bún mắm là đỉnh cao hội tụ của sản vật miền Tây: tôm sú, mực tươi, chả cá, cá lóc, thịt heo quay hòa quyện trong nồi nước lèo nấu từ cốt mắm cá sặc và cá linh Châu Đốc trứ danh.",
                    "flavor": "Đậm đà hương mắm sông Cửu Long, ngọt tự nhiên từ xương và hải sản, the cay ớt hiểm",
                    "cooking": "Nấu rã mắm cá linh cá sặc lấy nước cốt. Phi thơm sả băm ớt, đổ nước hầm xương vào đun sôi rồi thả cà tím, cá lóc, tôm sú, mực tươi.",
                    "origin": "Bắt nguồn từ mắm prohok Campuchia, sang miền Tây được cư dân nấu bằng mắm cá linh mùa nước nổi.",
                    "culture": "Phản ánh lối sống hào sảng, phóng khoáng gắn liền với hệ sinh thái sông nước Cửu Long.",
                    "price": "40.000 - 65.000 VNĐ / tô", "serving": "Kèm đĩa rau hơn 10 loại: rau đắng, bông súng, kèo nèo, bắp chuối",
                    "khmer_specialty": False, "featured": True
                },
                {
                    "label": "lau_mam",
                    "name": "Lẩu Mắm Cần Thơ", "khmer": "Lau Mam", "slug": "lau-mam-can-tho",
                    "category": "Món Lẩu & Canh Đồng", "province": "Cần Thơ",
                    "short": "Nồi lẩu thơm nức quy tụ hàng chục loại rau đồng nội và cá sông tươi ngon.",
                    "desc": "Được mệnh danh là bản hòa tấu ẩm thực ĐBSCL, lẩu mắm Cần Thơ quyến rũ thực khách bởi hương vị mắm cá linh ngạt ngào, kết hợp cá basa, cá lóc, ốc bươu, thịt ba rọi và hơn 20 loại rau dại miệt vườn.",
                    "flavor": "Béo ngọt, mặn mà đằm thắm, cay thơm mùi sả ớt, thanh mát từ các loại rau đồng",
                    "cooking": "Nấu rã mắm cá sặc và cá linh lọc kỹ. Xào sả băm tỏi ớt với ba rọi, châm nước mắm và nước dừa tươi đun sôi. Khi ăn nhúng cá, tôm, mực, cà tím và rau.",
                    "origin": "Gắn liền với lịch sử khai hoang mở cõi Nam Bộ từ thế kỷ 18 khi cá tôm mùa lũ dồi dào.",
                    "culture": "Biểu trưng của sự sum vầy gia đình trong những chiều mưa miền Tây sông nước.",
                    "price": "180.000 - 350.000 VNĐ / nồi", "serving": "Ăn kèm bún tươi và hơn 20 loại rau đồng: điên điển, so đũa, rau nhút, kèo nèo",
                    "khmer_specialty": False, "featured": True
                },
                {
                    "label": "banh_xeo_mientay",
                    "name": "Bánh Xèo Miền Tây", "khmer": "Banh Xeo", "slug": "banh-xeo-mien-tay",
                    "category": "Bánh Dân Gian", "province": "Bến Tre",
                    "short": "Bánh xèo khổng lồ giòn rụm với nhân củ hủ dừa, tép bạc, thịt ba chỉ và đậu xanh.",
                    "desc": "Khác biệt với bánh xèo miền Trung nhỏ và dày, bánh xèo miền Tây được đổ trên chảo lớn gang to, viền bánh mỏng tang vàng ruộm giòn tan, thơm lừng nước cốt dừa và nghệ.",
                    "flavor": "Giòn tan rụm vỏ, bùi ngọt củ hủ dừa, béo ngậy nước cốt dừa, thanh mát rau rừng",
                    "cooking": "Bột gạo xay pha nước cốt dừa, bột nghệ, hành lá. Đổ vá bột tráng mỏng quanh chảo thật to xèo một tiếng vang, rải tôm tép, thịt ba chỉ, giá đỗ, củ hủ dừa rồi đậy nắp.",
                    "origin": "Xuất hiện từ thời khẩn hoang, tên bánh bắt nguồn từ âm thanh reo vui khi vá bột đổ vào chảo dầu nóng.",
                    "culture": "Món ăn kết nối cộng đồng, thường làm trong những dịp giỗ chạp, ngày mùa gặt hái.",
                    "price": "35.000 - 70.000 VNĐ / cái", "serving": "Cuốn bánh tráng cùng lá cách, cải bẹ xanh, đọt xoài, chấm mắm tỏi ớt",
                    "khmer_specialty": False, "featured": True
                },
                {
                    "label": "banh_tet_tra_cuon",
                    "name": "Bánh Tét Trà Cuôn Trà Vinh", "khmer": "Num Tet Tra Cuon", "slug": "banh-tet-tra-cuon-tra-vinh",
                    "category": "Bánh Dân Gian", "province": "Trà Vinh",
                    "short": "Đòn bánh tét trứ danh màu xanh lá ngót, nếp dẻo thơm nhân trứng muối, thịt mỡ và đậu xanh.",
                    "desc": "Bánh tét Trà Cuôn xuất xứ từ xã Kim Hòa, huyện Cầu Ngang, Trà Vinh. Nếp được trộn nước cốt lá ngót tạo màu xanh lục tuyệt mỹ, nhân bánh gồm đậu xanh đãi vỏ, thịt ba rọi ướp gia vị đậm đà và trứng muối.",
                    "flavor": "Dẻo quánh hạt nếp, bùi béo đậu xanh, ngậy béo thịt mỡ và mằn mặn trứng muối",
                    "cooking": "Gạo nếp sáp ngâm nước lá rau ngót. Đậu xanh nấu chín tán nhuyễn. Gói chặt tay bằng lá chuối xiêm, buộc lạt tre đều đặn rồi nấu củi liên tục 8-10 tiếng.",
                    "origin": "Do bà Thạch Thị Mới (người Khmer) cùng các nghệ nhân làng Trà Cuôn sáng tạo nên từ những năm 1970.",
                    "culture": "Món bánh thiêng liêng trên bàn thờ gia tiên ngày Tết Cổ truyền và lễ hội Sen Dolta của người Khmer.",
                    "price": "80.000 - 140.000 VNĐ / đòn (1kg)", "serving": "Cắt khoanh ăn kèm dưa kiệu, tôm khô, dưa cải chua",
                    "khmer_specialty": True, "featured": True
                },
                {
                    "label": "hu_tieu_sa_dec",
                    "name": "Hủ Tiếu Sa Đéc Đồng Tháp", "khmer": "Hu Tieu Sa Dec", "slug": "hu-tieu-sa-dec",
                    "category": "Món Bún & Nước Dùng", "province": "Đồng Tháp",
                    "short": "Sợi hủ tiếu bột gạo Sa Đéc dai mềm tự nhiên cùng nước sốt trộn chua ngọt đậm vị.",
                    "desc": "Sa Đéc là thủ phủ làng nghề bột gạo hơn 100 năm tuổi. Sợi hủ tiếu Sa Đéc có màu trắng sữa, dai mềm không bở nát. Hủ tiếu khô chan sốt chua ngọt gia truyền sánh đỏ thơm nức.",
                    "flavor": "Dai mềm sợi bánh, nước dùng ngọt thanh tủy xương và mực nướng, sốt trộn đậm đà",
                    "cooking": "Trụng bánh hủ tiếu tươi Sa Đéc, xóc mỡ tỏi. Xếp tôm luộc, thịt nạc, gan, tim heo, rưới sốt tương chua ngọt đặc sánh. Kèm chén súp hầm xương sườn ngọt lịm.",
                    "origin": "Phát triển mạnh mẽ từ bến cảng thương mại Sa Đéc thế kỷ 19 ven sông Tiền.",
                    "culture": "Di sản làng nghề truyền thống quốc gia, niềm tự hào ẩm thực của người dân đất Sen Hồng.",
                    "price": "35.000 - 55.000 VNĐ / tô", "serving": "Kèm hẹ tươi, cần tàu, xà lách và chén tương ớt chua ngọt",
                    "khmer_specialty": False, "featured": True
                },
                {
                    "label": "hu_tieu_my_tho",
                    "name": "Hủ Tiếu Mỹ Tho Tiền Giang", "khmer": "Hu Tieu My Tho", "slug": "hu-tieu-my-tho",
                    "category": "Món Bún & Nước Dùng", "province": "Tiền Giang",
                    "short": "Sợi hủ tiếu trong veo giòn dai kết hợp nước lèo nấu từ tôm khô và khô mực nướng.",
                    "desc": "Hủ tiếu Mỹ Tho nổi tiếng nhờ sợi hủ tiếu gò Cát trứ danh - sợi nhỏ, trong và có độ dai giòn đặc biệt. Nước lèo ninh kỹ từ xương ống, tôm khô biển và khô mực nướng thơm lừng.",
                    "flavor": "Sợi giòn dai đặc trưng, nước lèo trong veo ngọt đậm vị hải sản khô sông nước",
                    "cooking": "Trụng nhanh sợi bánh hủ tiếu khô qua nước sôi. Cho xá xíu, tôm sú, thịt băm, bao tử heo, chan nước dùng trong vắt sôi sùng sục, rắc tóp mỡ giòn.",
                    "origin": "Ra đời từ những năm 1960 tại đô thị cổ Mỹ Tho - thương cảng sầm uất đầu tiên của miền Nam.",
                    "culture": "Top món ăn châu Á được vinh danh quốc tế, đại diện cho ẩm thực Tiền Giang.",
                    "price": "40.000 - 60.000 VNĐ / tô", "serving": "Dùng kèm giá sống, chanh ớt băm ngâm giấm",
                    "khmer_specialty": False, "featured": False
                },
                {
                    "label": "com_tam_long_xuyen",
                    "name": "Cơm Tấm Long Xuyên An Giang", "khmer": "Com Tam Long Xuyen", "slug": "com-tam-long-xuyen",
                    "category": "Bánh Dân Gian", "province": "An Giang",
                    "short": "Đĩa cơm tấm hạt nhuyễn phủ đều thịt nướng khìa xắt sợi mỏng, bì và trứng kho thái hạt lựu.",
                    "desc": "Cơm tấm Long Xuyên độc nhất vô nhị bởi hạt tấm nhuyễn mịn như hạt cát, thịt sườn được thái sợi nhỏ trải đều khắp mặt đĩa cơm thay vì để nguyên miếng to, điểm xuyết trứng kho xắt mỏng.",
                    "flavor": "Hạt cơm dẻo mịn bùi bùi, thịt khìa thơm mềm ngấm vị, mỡ hành béo ngậy, nước mắm kẹo",
                    "cooking": "Gạo tấm nhuyễn nấu bằng nồi gang giữ hơi. Thịt nạc dăm ướp mật ong ngũ vị đem nướng rồi xắt sợi mảnh. Trứng vịt kho rục xắt lát mỏng. Chan mỡ hành lá.",
                    "origin": "Sáng tạo độc đáo của người dân Long Xuyên giúp đĩa cơm tấm ngấm đều gia vị trong từng muỗng cơm.",
                    "culture": "Bữa sáng thân thuộc và là nét văn hóa ẩm thực bình dân bất hủ của người dân xứ An Giang.",
                    "price": "25.000 - 45.000 VNĐ / đĩa", "serving": "Chan nước mắm ớt chua ngọt đặc sệt kẹo, kèm dưa leo và củ cải ngâm chua",
                    "khmer_specialty": False, "featured": True
                },
                {
                    "label": "banh_tam_bi",
                    "name": "Bánh Tằm Bì Bạc Liêu", "khmer": "Banh Tam Bi", "slug": "banh-tam-bi-bac-lieu",
                    "category": "Bánh Dân Gian", "province": "Bạc Liêu",
                    "short": "Sợi bánh tằm se tay to mềm kết hợp bì thăn heo giòn bùi, mỡ hành và chan ngập nước cốt dừa.",
                    "desc": "Món ăn lạ miệng nhưng gây nghiện tột bậc của Bạc Liêu: sợi bánh làm từ bột gạo dẻo mềm như con tằm, ăn cùng bì heo trộn thính gạo thơm phức, rau thơm, chan nước mắm giấm ớt và nước cốt dừa béo ngậy.",
                    "flavor": "Vị béo ngậy nước cốt dừa hòa cùng vị chua cay mặn ngọt nước mắm và sợi bánh tằm dai mềm",
                    "cooking": "Xay bột gạo khuấy chín tới rồi se tay từng sợi bánh đem hấp. Trộn thính nếp với da heo thái chỉ và thịt nạc chiên. Nấu nước cốt dừa béo có chút muối sánh mịn.",
                    "origin": "Gắn liền với các khu chợ cổ Bạc Liêu, nơi giao thoa của hương vị ngọt ngào phương Nam.",
                    "culture": "Biểu trưng cho phong cách ẩm thực 'vừa mặn vừa béo ngọt' độc đáo phương Nam.",
                    "price": "30.000 - 45.000 VNĐ / đĩa", "serving": "Ăn kèm dưa leo băm, rau thơm, giá đỗ và ớt hiểm xay",
                    "khmer_specialty": False, "featured": False
                },
                {
                    "label": "bun_ken",
                    "name": "Bún Kèn Kiên Giang", "khmer": "Num Ken", "slug": "bun-ken-kien-giang",
                    "category": "Món Bún & Nước Dùng", "province": "Kiên Giang",
                    "short": "Bún chan nước cốt cá biển giã nhuyễn xào bột cà ri và sả ớt, đậm đà ngậy béo.",
                    "desc": "Bún kèn (từ tiếng Khmer 'Kèn' chỉ các món nấu có nước cốt dừa và bột nghệ vàng ươm) là đặc sản nức tiếng tại Hà Tiên và Phú Quốc. Thịt cá nhồng hoặc cá ngân luộc, giã tơi xào thơm cà ri.",
                    "flavor": "Vàng ươm bắt mắt, thơm lừng cà ri sả ớt, béo ngậy cốt dừa, ngọt đậm thịt cá biển",
                    "cooking": "Cá biển luộc gỡ xương, giã tơi xốp. Phi sả ớt nghệ tỏi xào thịt cá cho săn thơm. Đổ nước luộc cá và nước cốt dừa nấu sánh sệt màu vàng óng ánh.",
                    "origin": "Món ăn dân gian lâu đời của đồng bào Khmer vùng duyên hải Kiên Giang.",
                    "culture": "Món ăn sáng tinh hoa của vùng đất Hà Tiên và đảo ngọc Phú Quốc.",
                    "price": "30.000 - 50.000 VNĐ / tô", "serving": "Kèm đu đủ xanh bào sợi giòn, rau răm băm, bắp chuối và giá",
                    "khmer_specialty": True, "featured": True
                },
                {
                    "label": "com_dep_khmer",
                    "name": "Cốm Dẹp Khmer (Om Bok)", "khmer": "Om Bok", "slug": "com-dep-khmer-om-bok",
                    "category": "Đặc Sản Khmer Nam Bộ", "province": "Trà Vinh",
                    "short": "Lúa nếp non giã dẹp trộn dừa nạo và đường thốt nốt thơm lừng ngày hội Ok Om Bok.",
                    "desc": "Cốm dẹp là hạt ngọc thiêng liêng trong văn hóa Khmer Nam Bộ. Khi lúa nếp vừa ngậm sữa, người dân gặt về rang vừa chín trong nồi đất rồi cho vào cối bồng giã đều tay để tróc trấu, trộn dừa nạo sợi và đường thốt nốt.",
                    "flavor": "Dẻo dai thơm lừng mùi lúa mới, ngọt thanh đường thốt nốt, béo bùi dừa sợi",
                    "cooking": "Rang nếp non trong nồi đất than củi. Giã cối đôi nhịp nhàng khi nếp còn nóng. Sàng sẩy sạch trấu. Rưới nước dừa đường thốt nốt ủ mềm rồi rắc dừa nạo sợi.",
                    "origin": "Nghi thức dâng cúng thần Mặt Trăng trong lễ hội Ok Om Bok (rằm tháng 10 Âm lịch) tạ ơn mùa màng.",
                    "culture": "Linh hồn ẩm thực tâm linh và văn hóa truyền thống của đồng bào Khmer Nam Bộ.",
                    "price": "40.000 - 80.000 VNĐ / gói (500g)", "serving": "Bốc tay từng nhúm nhỏ thưởng thức để cảm nhận trọn vẹn vị ngọt mùa trăng",
                    "khmer_specialty": True, "featured": True
                },
                {
                    "label": "canh_chua_ca_linh",
                    "name": "Canh Chua Cá Linh Bông Điên Điển", "khmer": "Samlar Machu Trai Linh", "slug": "canh-chua-ca-linh-bong-dien-dien",
                    "category": "Món Lẩu & Canh Đồng", "province": "Đồng Tháp",
                    "short": "Hương vị mùa nước nổi với cá linh non mềm ngọt xương và sắc vàng rực bông điên điển.",
                    "desc": "Mỗi mùa nước nổi (tháng 9-11), con nước đỏ mang theo đàn cá linh non béo ngậy về. Nấu nồi canh chua với me dốt, bông điên điển vàng tươi giòn ngọt, ngò gai và ớt đỏ cắt lát tạo nên bức tranh thiên nhiên tuyệt mỹ.",
                    "flavor": "Chua thanh dịu mát, ngọt mềm béo ngậy thịt cá linh ngậm sữa, giòn giòn bông điên điển",
                    "cooking": "Dầm me vắt lấy vị chua. Nêm đường phèn, nước mắm. Thả cá linh non vào vừa chín tới, tắt bếp trút ngay bông điên điển vàng và rau om, ngò gai.",
                    "origin": "Gắn liền với mùa lũ tràn đồng - món quà thiên nhiên ban tặng cho Đồng Tháp Mười.",
                    "culture": "Biểu tượng kinh điển của ẩm thực mùa nước nổi ĐBSCL.",
                    "price": "80.000 - 150.000 VNĐ / bát lớn", "serving": "Dùng cùng cơm trắng nóng hổi và chén nước mắm nhĩ dầm ớt hiểm",
                    "khmer_specialty": False, "featured": True
                },
                {
                    "label": "ca_loc_nuong_trui",
                    "name": "Cá Lóc Nướng Trui Rơm", "khmer": "Trei Dot Rom", "slug": "ca-loc-nuong-trui-rom",
                    "category": "Món Nướng & Dân Dã", "province": "Đồng Tháp",
                    "short": "Cá lóc đồng tươi nguyên con xiên que tre vùi rơm khô nướng cháy đen thơm lừng.",
                    "desc": "Cá lóc vừa bắt dưới mương không đánh vảy, dùng thanh tre tươi xiên từ miệng đến đuôi cắm thẳng xuống đất, phủ đầy rơm khô đốt cháy ngùn ngụt. Khi tro tàn, cạo sạch lớp vảy cháy để lộ thớ thịt trắng phau nghi ngút khói.",
                    "flavor": "Thơm lừng mùi khói rơm đồng, ngọt thanh tự nhiên của thịt cá tươi, béo ngậy ruột cá",
                    "cooking": "Xiên cá cắm đất, chất ụ rơm đốt từ trên xuống. Khi rơm cháy hết, ủ thêm 5 phút. Cạo sạch vảy đen, rạch sống lưng rưới mỡ hành đậu phộng.",
                    "origin": "Ra đời từ những ngày đầu người đi khai hoang phương Nam dừng chân bên bờ kinh đồng lúa.",
                    "culture": "Hiện thân cho tính cách hào sảng, phóng khoáng, hòa mình với thiên nhiên Nam Bộ.",
                    "price": "120.000 - 200.000 VNĐ / con", "serving": "Cuốn bánh tráng với rau đắng, chuối chát, khế chua, chấm mắm me",
                    "khmer_specialty": False, "featured": True
                },
                {
                    "label": "banh_bo_thot_not",
                    "name": "Bánh Bò Thốt Nốt An Giang", "khmer": "Num Krouch Thnot", "slug": "banh-bo-thot-not-an-giang",
                    "category": "Chè & Món Tráng Miệng", "province": "An Giang",
                    "short": "Bánh bò vàng óng ánh rễ tre tơi xốp thơm ngát hương đường thốt nốt Bảy Núi.",
                    "desc": "Bánh bò thốt nốt là đặc sản ngọt ngào của người Chăm và Khmer tại Châu Đốc. Bánh có màu vàng sẫm óng ả nhờ đường thốt nốt nguyên chất, ruột bánh nở bung các sợi rễ tre xốp mềm, mặt bánh rắc dừa nạo bùi béo.",
                    "flavor": "Ngọt thanh không khé cổ, thoang thoảng hương thơm đặc trưng của thốt nốt, béo nhẹ dừa",
                    "cooking": "Ủ bột gạo lên men cơm rượu tự nhiên. Nấu tan đường thốt nốt với nước cốt dừa rồi trộn vào bột. Đổ khuôn hấp cách thủy hoặc nướng lá chuối.",
                    "origin": "Tận dụng nguồn mật hoa thốt nốt trù phú của vùng Thất Sơn Bảy Núi An Giang.",
                    "culture": "Món quà quê bình dị gắn kết tinh hoa nông nghiệp vùng bán sơn địa An Giang.",
                    "price": "30.000 - 50.000 VNĐ / ổ bánh", "serving": "Ăn trực tiếp khi còn ấm hoặc chấm nước cốt dừa mè rang",
                    "khmer_specialty": True, "featured": True
                },
                {
                    "label": "che_thot_not",
                    "name": "Chè Thốt Nốt An Giang", "khmer": "Bang-aem Thnot", "slug": "che-thot-not-an-giang",
                    "category": "Chè & Món Tráng Miệng", "province": "An Giang",
                    "short": "Món tráng miệng thanh mát với múi thốt nốt mềm dẻo trong veo ngập trong nước cốt dừa thơm.",
                    "desc": "Cùi thốt nốt mềm dẻo như thạch dừa nhưng thơm và thanh hơn, gọt tỉ mỉ ngâm vào nước cốt dừa béo và đường thốt nốt nấu lá dứa thơm mát, ăn cùng đá bào giải nhiệt mùa hè.",
                    "flavor": "Mát lạnh ngọt lành, giòn sần sật cùi thốt nốt non, béo thơm nước cốt dừa",
                    "cooking": "Cùi thốt nốt gọt sạch màng, xắt miếng vừa ăn. Nấu đường thốt nốt lá dứa cho sánh thơm. Hòa nước cốt dừa béo ngậy chan lên đá bào.",
                    "origin": "Sáng tạo bởi cộng đồng người Khmer vùng Bảy Núi từ nguồn cây thốt nốt bản địa.",
                    "culture": "Món ăn giải nhiệt trứ danh níu chân du khách khi ghé thăm miền biên viễn An Giang.",
                    "price": "20.000 - 35.000 VNĐ / ly", "serving": "Dùng lạnh với đá bào nhuyễn",
                    "khmer_specialty": True, "featured": False
                },
                {
                    "label": "goi_sau_dau",
                    "name": "Gỏi Sầu Đâu Khô Cá Sặc", "khmer": "Nhoam Sdao", "slug": "goi-sau-dau-kho-ca-sac",
                    "category": "Bánh Dân Gian", "province": "An Giang",
                    "short": "Món gỏi vị đắng hậu ngọt của lá sầu đâu non trộn cùng khô cá sặc rần nướng xé nhỏ.",
                    "desc": "Cây sầu đâu mọc hoang dã nhiều ở vùng biên giới An Giang. Đọt non và hoa sầu đâu có vị đắng gắt ban đầu nhưng để lại vị ngọt hậu sâu lắng, được trộn cùng khô cá sặc rần nướng thơm phức xé sợi, dưa leo băm và sốt mắm me.",
                    "flavor": "Tiền đắng hậu ngọt, mằn mặn khô cá nướng, chua cay nồng nàn nước mắm me",
                    "cooking": "Trần sơ đọt sầu đâu qua nước sôi giảm bớt vị đắng. Khô cá sặc nướng than hoa xé nhỏ. Trộn đều dưa leo băm sợi, thịt ba rọi luộc và rưới sốt mắm me sánh kẹo.",
                    "origin": "Bắt nguồn từ món gỏi Nhoam Sdao của người Khmer Campuchia du nhập vào Tây Nam Bộ.",
                    "culture": "Minh chứng cho triết lý ẩm thực cân bằng âm dương và bài thuốc dân gian bổ ích.",
                    "price": "60.000 - 100.000 VNĐ / đĩa", "serving": "Chấm nước mắm me chua ngọt cay nồng, ăn cùng cơm hoặc làm món nhắm",
                    "khmer_specialty": True, "featured": True
                },
                {
                    "label": "cha_lua_hai_hau",
                    "name": "Chả Lụa Miền Tây", "khmer": "Gio Lua Mien Tay", "slug": "cha-lua-mien-tay",
                    "category": "Bánh Dân Gian", "province": "Long An",
                    "short": "Đòn chả lụa thịt heo nóng giòn ngọt thịt gói lá chuối tiêu truyền thống.",
                    "desc": "Đòn chả lụa miền Tây dẻo dai tự nhiên nhờ thịt heo tươi mới mổ còn ấm nóng giã nhuyễn, nêm nước mắm nhĩ ngon và tiêu sọ đập giập, gói chặt bằng nhiều lớp lá chuối tươi rồi luộc chín thơm ngát.",
                    "flavor": "Dai giòn tự nhiên không hàn the, ngọt đậm thịt nạc tươi, the cay hạt tiêu sọ",
                    "cooking": "Thịt nạc đùi heo tươi quết nhuyễn cùng mỡ phần hạt lựu, nêm nước mắm cốt và tiêu sọ. Gói kín trong lá chuối và luộc đều lửa.",
                    "origin": "Món ăn truyền thống trong mâm cỗ giỗ chạp và cưới hỏi phương Nam qua nhiều thế kỷ.",
                    "culture": "Gắn liền với ngày đoàn tụ gia đình dịp Tết Nguyên Đán.",
                    "price": "150.000 - 220.000 VNĐ / kg", "serving": "Cắt lát chấm muối tiêu chanh hoặc kẹp bánh mì, bánh ướt",
                    "khmer_specialty": False, "featured": False
                },
                {
                    "label": "chao_ca_loc_rau_dang",
                    "name": "Cháo Cá Lóc Rau Đắng", "khmer": "Chao Ca Loc Rau Dang", "slug": "chao-ca-loc-rau-dang",
                    "category": "Món Bún & Nước Dùng", "province": "Hậu Giang",
                    "short": "Tô cháo hoa gạo rang thơm lừng, thịt cá lóc đồng ngọt thanh cùng rổ rau đắng đất mơn mởn.",
                    "desc": "Gạo tẻ thơm được rang vàng trước khi nấu cháo hoa bung xốp. Cá lóc đồng béo tròn luộc chín gỡ từng thớ thịt trắng ngần ướp hành tiêu xào săn. Khi ăn, gắp nhúm rau đắng đất tươi rói vào đáy tô rồi múc cháo sôi chan lên.",
                    "flavor": "Ngọt thanh cháo hoa, béo thơm thịt cá lóc, vị đắng thanh tao làm bừng tỉnh vị giác của rau đắng đất",
                    "cooking": "Rang gạo vàng ninh nhừ. Cá lóc làm sạch luộc lấy nước hầm cháo, thịt ướp tiêu hành tím phi thơm. Cho rau đắng đất vào tô, múc cháo nóng phủ lên, rắc tiêu gừng thái sợi.",
                    "origin": "Đặc sản mộc mạc của vùng đất phù sa sông Hậu, nơi rau đắng đất mọc hoang xanh tốt sau mưa.",
                    "culture": "Món ăn dưỡng sinh giải cảm, đượm nghĩa tình hiếu đễ của con người Nam Bộ.",
                    "price": "30.000 - 50.000 VNĐ / tô", "serving": "Ăn nóng bốc khói cùng chén nước mắm nhĩ ớt hiểm cay nồng",
                    "khmer_specialty": False, "featured": False
                },
                {
                    "label": "banh_it_tran",
                    "name": "Bánh Ít Trần Miền Tây", "khmer": "Num Bort Chenh", "slug": "banh-it-tran-mien-tay",
                    "category": "Bánh Dân Gian", "province": "Vĩnh Long",
                    "short": "Viên bánh nếp trắng mềm mịn nhân tôm thịt mộc nhĩ phủ mỡ hành béo ngậy.",
                    "desc": "Khác với bánh ít lá gai gói ngọt, bánh ít trần là món mặn làm từ bột nếp dẻo quánh, bao lấy nhân tôm khô băm, thịt nạc và đậu xanh bùi béo. Từng viên bánh tròn trịa được luộc chín trong veo, rưới mỡ hành lá xanh mướt.",
                    "flavor": "Dẻo dính đầu lưỡi, bùi béo đậu xanh, đậm đà nhân tôm thịt, mỡ hành ngậy béo",
                    "cooking": "Nhào bột nếp mịn. Xào chín nhân thịt heo xay, tôm khô, củ sắn và đậu xanh. Vo tròn bột bọc nhân đem luộc chín nổi trên mặt nước. Vớt ra thoa mỡ hành.",
                    "origin": "Biến thể mộc mạc từ bánh ít truyền thống, thịnh hành khắp các chợ làng quê sông nước.",
                    "culture": "Món ăn xế chiều ấm áp quen thuộc của tuổi thơ bao thế hệ người miền Tây.",
                    "price": "20.000 - 35.000 VNĐ / đĩa", "serving": "Chấm nước mắm chua ngọt pha loãng rắc cà rốt củ cải sợi",
                    "khmer_specialty": False, "featured": False
                },
                {
                    "label": "vit_nau_chao",
                    "name": "Vịt Nấu Chao Cần Thơ", "khmer": "Vit Nau Chao Can Tho", "slug": "vit-nau-chao-can-tho",
                    "category": "Món Lẩu & Canh Đồng", "province": "Cần Thơ",
                    "short": "Món lẩu trứ danh Tây Đô với thịt vịt xiêm ngậy béo hầm cùng chao đỏ và khoai môn dẻo bùi.",
                    "desc": "Vịt nấu chao Cần Thơ từng lọt top 100 món ăn đặc sản tiêu biểu Việt Nam. Thịt vịt đồng chắc thịt khử mùi gừng rượu kỹ, ướp đẫm chao trắng chao đỏ rồi xào săn, ninh cùng khoai môn sáp bở bùi và nước dừa xiêm thanh ngọt.",
                    "flavor": "Béo ngậy hương chao lên men, bùi bở khoai môn, ngọt đậm thịt vịt, cay ấm gừng ớt",
                    "cooking": "Ướp thịt vịt xiêm với chao đỏ, chao trắng, đường, tỏi ớt. Phi thơm xào săn thịt vịt, đổ nước dừa tươi hầm mềm. Thêm khoai môn chiên sơ vào nấu chín bùi.",
                    "origin": "Xuất phát từ hẻm 1 đường Lý Tự Trọng (Cần Thơ) từ những năm cuối thập niên 80.",
                    "culture": "Món ăn giao lưu bạn bè, sum họp ấm cúng của người dân sông nước sau ngày dài lao động.",
                    "price": "150.000 - 280.000 VNĐ / nồi", "serving": "Nhúng rau muống đồng, cải xanh và chấm nước sốt chao pha ớt đường chanh",
                    "khmer_specialty": False, "featured": True
                },
                {
                    "label": "kho_qua_ca_chao",
                    "name": "Cá Kho Tộ Miền Tây", "khmer": "Trei Kho To", "slug": "ca-kho-to-mien-tay",
                    "category": "Món Nướng & Dân Dã", "province": "Bến Tre",
                    "short": "Khúc cá lóc cá hú kho trong tộ đất sánh nâu cánh gián thơm lừng nước màu dừa.",
                    "desc": "Niêu cá kho tộ đất đun liu riu củi lửa là ký ức khó phai trong mỗi bữa cơm miền Tây. Từng khúc cá săn chắc, thấm đẫm nước màu dừa Bến Tre nâu óng ả, hạt tiêu sọ cay nồng hòa cùng tóp mỡ béo ngậy.",
                    "flavor": "Mặn mòi đậm vị, ngọt béo nước dừa xiêm, cay nồng ớt hiểm và hạt tiêu, thơm mùi khói bếp",
                    "cooking": "Ướp cá với nước mắm ngon, đường cát, nước màu dừa, hành tỏi ớt băm. Xếp vào tộ đất, đun lửa lớn sôi rồi hạ lửa liu riu cho nước kho kẹo lại như mật ong, thả tóp mỡ.",
                    "origin": "Gắn với phong tục nấu nướng bằng tộ đất nung truyền thống của người dân Nam Bộ.",
                    "culture": "Hạt nhân của mâm cơm gia đình truyền thống bên cạnh bát canh chua mùa nước.",
                    "price": "60.000 - 120.000 VNĐ / tộ", "serving": "Ăn cùng cơm nóng hổi, quẹt đọt nhãn lồng luộc hoặc dưa leo giòn rụm",
                    "khmer_specialty": False, "featured": False
                },
                {
                    "label": "mam_ba_khia",
                    "name": "Mắm Ba Khía Rạch Gốc Cà Mau", "khmer": "Kdam Prohok Rach Goc", "slug": "mam-ba-khia-rach-goc-ca-mau",
                    "category": "Bánh Dân Gian", "province": "Cà Mau",
                    "short": "Ba khía muối từ rừng đước Rạch Gốc trộn chanh tỏi ớt đường giòn rụm thơm lừng.",
                    "desc": "Con ba khía sống nơi chân rừng ngập mặn ăn trái mắm đen rụng nên gạch son đầy ắp. Muối ba khía Rạch Gốc chuẩn vị phải giữ được độ tươi giòn, đem xé yếm trộn với tỏi đập giập, ớt chỉ thiên cay xé, đường cát vàng và vắt đẫm nước cốt chanh.",
                    "flavor": "Mặn mòi vị biển rừng ngập mặn, cay nồng xé lưỡi tỏi ớt, chua ngọt hài hòa và giòn tan",
                    "cooking": "Ba khía ngâm nước muối hột đúng độ mặn trong lu sành. Sau 5-7 ngày muối chín, vớt ra tách yếm xé nhỏ, bóp đều với đường, chanh, tỏi ớt và khế chua.",
                    "origin": "Tập quán ẩm thực lâu đời của người đi rừng đước U Minh và mũi Cà Mau qua bao thế hệ.",
                    "culture": "Di sản văn hóa phi vật thể quốc gia, món ăn biểu tượng cho sự kiên cường của vùng Đất Mũi.",
                    "price": "70.000 - 130.000 VNĐ / hũ (500g)", "serving": "Ăn cùng cơm nguội dẻo hoặc gỏi đu đủ xanh giòn tan",
                    "khmer_specialty": True, "featured": True
                },
                {
                    "label": "chuoi_nep_nuong",
                    "name": "Chuối Nếp Nướng Nước Cốt Dừa", "khmer": "Chek Ang Num", "slug": "chuoi-nep-nuong-nuoc-cot-dua",
                    "category": "Chè & Món Tráng Miệng", "province": "Vĩnh Long",
                    "short": "Trái chuối xiêm ngọt lịm bọc xôi nếp dẻo thơm nướng trên than hồng rưới đẫm cốt dừa béo ngậy.",
                    "desc": "Chuối xiêm chín tới được bọc lớp xôi nếp xào nước cốt dừa, quấn bên ngoài lớp lá chuối tươi rồi nướng trên bếp than hồng. Vỏ nếp bên ngoài cháy giòn vàng ruộm, bên trong dẻo mềm, ruột chuối ngọt lịm, chan nước cốt dừa béo ngậy rắc mè rang.",
                    "flavor": "Giòn tan vỏ nếp xém lửa, dẻo ngọt ruột chuối chín, béo bùi nước cốt dừa và thơm lừng mè rang",
                    "cooking": "Nấu xôi nếp với nước cốt dừa. Ép dẹp xôi bọc quanh trái chuối xiêm chín. Quấn lá chuối nướng lửa than vàng giòn. Cắt khúc chan cốt dừa bột báng.",
                    "origin": "Món quà ăn vặt dân dã đường phố miền Tây từng được đài CNN bình chọn là một trong những món tráng miệng ngon nhất thế giới.",
                    "culture": "Đại diện cho sự sáng tạo tài tình của người phụ nữ Nam Bộ từ nguyên liệu miệt vườn.",
                    "price": "15.000 - 25.000 VNĐ / phần", "serving": "Ăn nóng hổi rưới nước cốt dừa béo rắc hạt mè rang vàng thơm",
                    "khmer_specialty": False, "featured": True
                }
            ]

            for spec in foods_specs:
                cat_name = spec["category"]
                featured = spec["featured"]
                view_count = 120
                recognition_count = 45
                if spec["label"] in FOOD_METADATA_UPDATES:
                    cat_name, featured, view_count, recognition_count = FOOD_METADATA_UPDATES[spec["label"]]

                cat_id = cat_map.get(cat_name, 1)
                prov_id = prov_map.get(spec["province"], 1)

                food = Food(
                    name=spec["name"],
                    khmer_name=spec["khmer"],
                    slug=spec["slug"],
                    ai_class_label=spec["label"],
                    short_description=spec["short"],
                    description=spec["desc"],
                    flavor_profile=spec["flavor"],
                    cooking_guide=spec["cooking"],
                    origin_history=spec["origin"],
                    cultural_significance=spec["culture"],
                    price_range=spec["price"],
                    serving_style=spec["serving"],
                    is_khmer_specialty=spec["khmer_specialty"],
                    is_featured=featured,
                    category_id=cat_id,
                    province_id=prov_id,
                    view_count=view_count,
                    recognition_count=recognition_count,
                )
                db.add(food)
                db.flush()

                # Add image
                img_url = create_placeholder_food_image(spec["slug"], spec["name"])
                food_img = FoodImage(
                    food_id=food.id,
                    image_url=img_url,
                    caption=spec["name"],
                    is_primary=True
                )
                db.add(food_img)

            db.commit()
            print(f"[DB Init] Seeded {len(foods_specs)} Foods & Images.")

        # 5b. Seed Ingredients & Food-Ingredient links if missing
        if db.query(FoodIngredient).count() == 0:
            seed_ingredients_for_all_foods(db)

        # 6. Seed AI Models
        if db.query(AIModel).count() == 0:
            ai_models_data = [
                AIModel(
                    id=1,
                    model_name="MekongFood-MobileNetV3",
                    architecture="MobileNetV3-Small",
                    version="v1.0.0-mobilenetv3",
                    accuracy_top1=0.992,
                    accuracy_top3=1.000,
                    f1_score=0.991,
                    file_path="weights/mobilenetv3_mekong.pt",
                    is_active=True,
                    parameters_count=2540000,
                    size_mb=5.89,
                    trained_epochs=5
                ),
                AIModel(
                    id=2,
                    model_name="MekongFood-ResNet18",
                    architecture="ResNet-18",
                    version="v1.0.0-resnet18",
                    accuracy_top1=0.931,
                    accuracy_top3=0.978,
                    f1_score=0.929,
                    file_path="weights/resnet18_mekong.pt",
                    is_active=False,
                    parameters_count=11680000,
                    size_mb=42.68,
                    trained_epochs=5
                ),
                AIModel(
                    id=3,
                    model_name="MekongFood-EfficientNetB0",
                    architecture="EfficientNet-B0",
                    version="v1.0.0-efficientnet-b0",
                    accuracy_top1=0.951,
                    accuracy_top3=0.989,
                    f1_score=0.950,
                    file_path="weights/efficientnet_b0_mekong.pt",
                    is_active=False,
                    parameters_count=5290000,
                    size_mb=15.41,
                    trained_epochs=5
                )
            ]
            db.add_all(ai_models_data)
            db.commit()
            print("[DB Init] Seeded AI Models registry.")

        _sync_postgres_sequences(db)
        print("[DB Init] Database initialization complete!")

    finally:
        if own_session:
            db.close()


def seed_ingredients_for_all_foods(db: Session) -> None:
    """Idempotently populate master ingredients and link them to all 25 dishes."""
    existing_ings = {ing.name: ing for ing in db.query(Ingredient).all()}
    for name, (ing_type, desc) in INGREDIENTS_CATALOG.items():
        if name not in existing_ings:
            ing = Ingredient(name=name, type=ing_type, description=desc)
            db.add(ing)
            db.flush()
            existing_ings[name] = ing

    existing_links = {
        (fi.food_id, fi.ingredient_id) for fi in db.query(FoodIngredient).all()
    }
    foods = db.query(Food).all()
    added_links = 0
    for food in foods:
        spec_list = FOOD_INGREDIENTS_SPEC.get(food.ai_class_label, [])
        for ing_name, qty, is_key in spec_list:
            ing = existing_ings.get(ing_name)
            if ing and (food.id, ing.id) not in existing_links:
                db.add(
                    FoodIngredient(
                        food_id=food.id,
                        ingredient_id=ing.id,
                        quantity=qty,
                        is_key_ingredient=is_key,
                    )
                )
                existing_links.add((food.id, ing.id))
                added_links += 1
    db.commit()
    print(f"[DB Init] Seeded {len(existing_ings)} ingredients & {added_links} food links.")


def sync_curated_culinary_data(db: Session) -> None:
    """Sync curated categories, featured flags, popularity counts, and ingredients to existing DB."""
    cat_map = {c.name: c.id for c in db.query(Category).all()}
    foods = db.query(Food).all()
    updated = 0
    for food in foods:
        meta = FOOD_METADATA_UPDATES.get(food.ai_class_label)
        if not meta:
            continue
        cat_name, featured, view_count, rec_count = meta
        food.category_id = cat_map.get(cat_name, food.category_id)
        food.is_featured = featured
        food.view_count = view_count
        food.recognition_count = rec_count
        updated += 1
    db.commit()
    seed_ingredients_for_all_foods(db)
    _sync_postgres_sequences(db)
    print(f"[DB Sync] Updated metadata for {updated} foods.")


def _sync_postgres_sequences(db: Session) -> None:
    """Keep PostgreSQL SERIAL sequences synced after explicit-ID seed inserts."""
    if engine.dialect.name != "postgresql":
        return

    tables_with_serial_id = (
        "roles",
        "users",
        "categories",
        "provinces",
        "foods",
        "food_images",
        "ingredients",
        "recognition_history",
        "recognition_results",
        "favorites",
        "notifications",
        "feedbacks",
        "ai_models",
    )
    for table in tables_with_serial_id:
        db.execute(
            text(
                f"SELECT setval(pg_get_serial_sequence('{table}', 'id'), "
                f"COALESCE((SELECT MAX(id) FROM {table}), 1), "
                f"EXISTS(SELECT 1 FROM {table}))"
            )
        )
    db.commit()


if __name__ == "__main__":
    init_db()
