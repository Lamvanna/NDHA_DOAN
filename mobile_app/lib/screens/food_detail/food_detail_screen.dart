import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../config/api_constants.dart';
import '../../models/food_model.dart';
import '../../providers/food_provider.dart';
import '../../providers/favorite_provider.dart';
import '../../widgets/food_card.dart';
import 'ingredients_recipe_screen.dart';
import 'origin_culture_screen.dart';
import 'related_foods_screen.dart';

class FoodDetailScreen extends StatefulWidget {
  final int foodId;
  final FoodModel? initialFood;

  const FoodDetailScreen({
    Key? key,
    required this.foodId,
    this.initialFood,
  }) : super(key: key);

  @override
  State<FoodDetailScreen> createState() => _FoodDetailScreenState();
}

class _FoodDetailScreenState extends State<FoodDetailScreen> {
  FoodModel? _food;
  bool _isLoading = true;
  int _selectedTab = 0; // 0: Nguyên liệu & Cách chế biến, 1: Lịch sử & Văn hóa, 2: Món ăn liên quan
  int _relatedFilter = 0; // 0: Tất cả, 1: Cùng tỉnh, 2: Cùng loại, 3: Khmer
  int _currentImageIndex = 0;
  final PageController _imagePageController = PageController();

  @override
  void dispose() {
    _imagePageController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _food = widget.initialFood;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    final foodProvider = context.read<FoodProvider>();
    final detailed = await foodProvider.getFoodDetail(widget.foodId);
    if (mounted) {
      setState(() {
        _food = detailed ?? _food;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final food = _food;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF14241B) : const Color(0xFFFFFCF5);
    final textColor = isDark ? Colors.white : const Color(0xFF19452D);

    if (food == null && _isLoading) {
      return Scaffold(
        backgroundColor: bgColor,
        body: const Center(child: CircularProgressIndicator(color: AppTheme.primaryGreen)),
      );
    }

    if (food == null) {
      return Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
        body: const Center(child: Text('Không tìm thấy thông tin món ăn.')),
      );
    }

    final isFav = context.select<FavoriteProvider, bool>((p) => p.isFavorite(food.id));

    // Build deduplicated gallery items (supports both initialFood primaryImage and full FoodDetail.images)
    final List<Map<String, String>> galleryItems = [];
    final seenUrls = <String>{};
    String resolveUrl(String raw) => raw.startsWith('/') ? '${ApiConstants.serverOrigin}$raw' : raw;

    for (final img in food.images) {
      if (img.imageUrl.isEmpty) continue;
      final full = resolveUrl(img.imageUrl);
      if (seenUrls.add(full)) {
        galleryItems.add({
          'url': full,
          'caption': img.caption ?? food.name,
        });
      }
    }
    if (food.primaryImage != null && food.primaryImage!.isNotEmpty) {
      final full = resolveUrl(food.primaryImage!);
      if (seenUrls.add(full)) {
        galleryItems.insert(0, {'url': full, 'caption': food.name});
      }
    }

    // Default rating calculation
    final double rating = (food.id % 5 == 0) ? 4.9 : (food.id % 3 == 0) ? 4.7 : 4.8;
    final String reviewsCount = (food.id % 2 == 0) ? '2.5k' : '1.8k';

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // Scrollable Page Content
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ==========================================
                // 1. HERO SWIPEABLE IMAGE GALLERY WITH OVERLAY BADGE
                // ==========================================
                Stack(
                  children: [
                    Container(
                      height: 320,
                      width: double.infinity,
                      color: isDark ? const Color(0xFF1E3326) : const Color(0xFFE8F1E5),
                      child: galleryItems.isNotEmpty
                          ? PageView.builder(
                              controller: _imagePageController,
                              itemCount: galleryItems.length,
                              onPageChanged: (idx) {
                                setState(() => _currentImageIndex = idx);
                              },
                              itemBuilder: (context, index) {
                                final item = galleryItems[index];
                                final imgWidget = Image.network(
                                  item['url']!,
                                  fit: BoxFit.cover,
                                  cacheWidth: 960,
                                  gaplessPlayback: true,
                                  errorBuilder: (_, __, ___) => _buildImagePlaceholder(),
                                );
                                return GestureDetector(
                                  onTap: () => _openGalleryLightbox(galleryItems, index),
                                  child: index == 0
                                      ? Hero(tag: 'food-img-${food.id}', child: imgWidget)
                                      : imgWidget,
                                );
                              },
                            )
                          : _buildImagePlaceholder(),
                    ),

                    // Subtle bottom gradient for dot & badge readability
                    if (galleryItems.isNotEmpty)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 84,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withOpacity(0.38),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                    // Top Action Buttons (Back & Favorite)
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Back Button
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.12),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.arrow_back_rounded,
                                  color: Color(0xFF1F2937),
                                  size: 22,
                                ),
                              ),
                            ),

                            // Top Right Favorite Button
                            GestureDetector(
                              onTap: () => context.read<FavoriteProvider>().toggleFavorite(food),
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.12),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                  color: isFav ? const Color(0xFFEF4444) : const Color(0xFFDC2626),
                                  size: 22,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Bottom Left Photo Counter & Dots Indicator
                    if (galleryItems.length > 1)
                      Positioned(
                        bottom: 24,
                        left: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.55),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.photo_library_rounded, color: Colors.white, size: 13),
                              const SizedBox(width: 5),
                              Text(
                                '${(_currentImageIndex.clamp(0, galleryItems.length - 1)) + 1}/${galleryItems.length}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 7),
                              ...List.generate(galleryItems.length, (idx) {
                                final active = idx == _currentImageIndex.clamp(0, galleryItems.length - 1);
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  margin: const EdgeInsets.symmetric(horizontal: 2),
                                  width: active ? 14 : 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: active ? const Color(0xFFFFD54F) : Colors.white.withOpacity(0.5),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ),

                    // Bottom Right Rating Badge Overlay
                    Positioned(
                      bottom: 24,
                      right: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF28613F).withOpacity(0.92),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.15),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 18),
                            const SizedBox(width: 4),
                            Text(
                              '$rating ($reviewsCount đánh giá)',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Curved transition into body
                    Positioned(
                      bottom: -1,
                      left: 0,
                      right: 0,
                      child: Container(
                        height: 20,
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
                        ),
                      ),
                    ),
                  ],
                ),

                // ==========================================
                // 2. DISH TITLE, LOCATION & SUMMARY DESCRIPTION
                // ==========================================
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Dish Name with Green Leaf Icon
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F1E5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.eco_rounded,
                              color: Color(0xFF28613F),
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              food.name,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: textColor,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Location Row
                      Row(
                        children: [
                          const Icon(Icons.location_on_rounded, color: Color(0xFFEF4444), size: 17),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${food.provinceName ?? "Trà Vinh"}, Đồng bằng sông Cửu Long',
                              style: TextStyle(
                                fontSize: 13.5,
                                color: isDark ? Colors.white70 : const Color(0xFF555D56),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Overview Paragraph
                      Text(
                        food.description.isNotEmpty ? food.description : food.shortDescription,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: isDark ? Colors.white70 : const Color(0xFF4B5563),
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ==========================================
                      // 3. THREE QUICK INFO CARDS
                      // ==========================================
                      Row(
                        children: [
                          // 1. Đặc trưng
                          Expanded(
                            child: _buildInfoCard(
                              icon: Icons.restaurant_rounded,
                              title: 'Đặc trưng:',
                              value: food.flavorProfile ?? 'Đậm đà, thơm ngon',
                              isDark: isDark,
                            ),
                          ),
                          const SizedBox(width: 8),

                          // 2. Xuất xứ
                          Expanded(
                            child: _buildInfoCard(
                              icon: Icons.location_on_rounded,
                              title: 'Xuất xứ:',
                              value: food.provinceName ?? 'Trà Vinh',
                              isDark: isDark,
                            ),
                          ),
                          const SizedBox(width: 8),

                          // 3. Độ phổ biến
                          Expanded(
                            child: _buildInfoCard(
                              icon: Icons.star_rounded,
                              title: 'Độ phổ biến:',
                              value: 'Rất cao',
                              isDark: isDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // ==========================================
                      // 4. "ĐẶC ĐIỂM NỔI BẬT" CARD
                      // ==========================================
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF1E3326) : const Color(0xFFF0F7F2),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFF28613F).withOpacity(0.12),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header
                            Row(
                              children: const [
                                Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 22),
                                SizedBox(width: 8),
                                Text(
                                  'Đặc điểm nổi bật',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF19452D),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Bullet Checkmarks with Decorative Right Image
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  flex: 6,
                                  child: Column(
                                    children: [
                                      _buildCheckItem('Hương vị đặc trưng ${food.isKhmerSpecialty ? "Khmer Nam Bộ" : "miền Tây"}', isDark),
                                      const SizedBox(height: 8),
                                      _buildCheckItem(
                                        food.flavorProfile != null && food.flavorProfile!.isNotEmpty
                                            ? food.flavorProfile!
                                            : 'Hương vị truyền thống đậm đà, thơm ngon',
                                        isDark,
                                      ),
                                      const SizedBox(height: 8),
                                      _buildCheckItem('Nguyên liệu tươi sạch từ ${food.provinceName ?? "ĐBSCL"}', isDark),
                                      const SizedBox(height: 8),
                                      _buildCheckItem('Gắn liền bản sắc văn hóa địa phương', isDark),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 4,
                                  child: Opacity(
                                    opacity: 0.85,
                                    child: Image.asset(
                                      'assets/images/detail_pagoda_art.png',
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) => Center(
                                        child: Icon(
                                          Icons.temple_buddhist_rounded,
                                          size: 68,
                                          color: const Color(0xFF28613F).withOpacity(0.2),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ==========================================
                      // 5. "NGUỒN GỐC VÀ VĂN HÓA" CARD
                      // ==========================================
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF253327) : const Color(0xFFFAF1E8),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFF79543A).withOpacity(0.15),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header
                            Row(
                              children: const [
                                Icon(Icons.location_on_rounded, color: Color(0xFF79543A), size: 22),
                                SizedBox(width: 8),
                                Text(
                                  'Nguồn gốc và văn hóa',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF19452D),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    (food.originHistory != null && food.originHistory!.trim().isNotEmpty)
                                        ? food.originHistory!
                                        : '${food.name} mang đậm dấu ấn ẩm thực ${food.isKhmerSpecialty ? "cộng đồng Khmer Nam Bộ" : "miền Tây sông nước"} tại ${food.provinceName ?? "ĐBSCL"}, thường hiện diện trong đời sống hàng ngày và các dịp lễ hội truyền thống.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: isDark ? Colors.white70 : const Color(0xFF4A5568),
                                      height: 1.45,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: SizedBox(
                                    width: 90,
                                    height: 70,
                                    child: Image.asset(
                                      'assets/images/detail_pagoda_photo.png',
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        color: const Color(0xFFE8F1E5),
                                        child: const Icon(Icons.image_outlined, color: Color(0xFF28613F)),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ==========================================
                      // 6. THREE INTERACTIVE PILL TABS
                      // ==========================================
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildTabPill(
                              index: 0,
                              icon: Icons.soup_kitchen_rounded,
                              label: 'Nguyên liệu &\nCách chế biến',
                            ),
                            const SizedBox(width: 10),
                            _buildTabPill(
                              index: 1,
                              icon: Icons.auto_stories_rounded,
                              label: 'Lịch sử &\nVăn hóa',
                            ),
                            const SizedBox(width: 10),
                            _buildTabPill(
                              index: 2,
                              icon: Icons.lightbulb_outline_rounded,
                              label: 'Món ăn\nliên quan',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // ==========================================
                      // 7. ACTIVE TAB CONTENT
                      // ==========================================
                      _buildActiveTabContent(food, isDark),

                      const SizedBox(height: 36),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // HELPER WIDGETS
  // ==========================================

  void _openGalleryLightbox(List<Map<String, String>> items, int initialIdx) {
    final controller = PageController(initialPage: initialIdx);
    int activeIdx = initialIdx;
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.92),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Stack(
          children: [
            PageView.builder(
              controller: controller,
              itemCount: items.length,
              onPageChanged: (idx) => setModalState(() => activeIdx = idx),
              itemBuilder: (_, idx) => InteractiveViewer(
                minScale: 0.9,
                maxScale: 4.0,
                child: Center(
                  child: Image.network(
                    items[idx]['url']!,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => _buildImagePlaceholder(),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 40,
              left: 16,
              right: 16,
              child: Material(
                color: Colors.transparent,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        '${activeIdx + 1}/${items.length} • ${items[activeIdx]['caption'] ?? ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Container(
      color: const Color(0xFFE8F1E5),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_outlined, size: 48, color: const Color(0xFF28613F).withOpacity(0.4)),
            const SizedBox(height: 6),
            Text(
              'Hình ảnh món ăn',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF28613F).withOpacity(0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E3326) : const Color(0xFFFBF6EE),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF2A4535) : const Color(0xFFF0E8DC),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, color: const Color(0xFFF39A35), size: 24),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : const Color(0xFF19452D),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white70 : const Color(0xFF555D56),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckItem(String text, bool isDark) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Icon(Icons.check_circle_rounded, color: Color(0xFF28613F), size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.white : const Color(0xFF2D3748),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTabPill({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final isSelected = _selectedTab == index;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTab = index;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF28613F)
              : (isDark ? const Color(0xFF1E3326) : const Color(0xFFF3F4F6)),
          borderRadius: BorderRadius.circular(16),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF28613F).withOpacity(0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected
                  ? Colors.white
                  : (isDark ? Colors.white70 : const Color(0xFF374151)),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected
                    ? Colors.white
                    : (isDark ? Colors.white70 : const Color(0xFF374151)),
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveTabContent(FoodModel food, bool isDark) {
    final titleColor = isDark ? Colors.white : const Color(0xFF19452D);
    final bodyColor = isDark ? Colors.white70 : const Color(0xFF4B5563);
    final cardBg = isDark ? const Color(0xFF1E3326) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2A4535) : const Color(0xFFE5E7EB);

    if (_selectedTab == 0) {
      // TAB 0: NGUYÊN LIỆU & CÁCH CHẾ BIẾN
      final ingredientLines = food.ingredients.isNotEmpty
          ? food.ingredients
              .map((ing) => ing.quantity != null && ing.quantity!.isNotEmpty
                  ? '${ing.name} (${ing.quantity})'
                  : ing.name)
              .toList()
          : [
              'Nguyên liệu tươi đặc trưng của vùng ${food.provinceName ?? "ĐBSCL"}',
              'Gia vị truyền thống và rau thơm ăn kèm',
            ];

      final rawSteps = (food.cookingGuide ?? '')
          .split(RegExp(r'\r?\n'))
          .map((s) => s.trim().replaceFirst(RegExp(r'^\d+[\.\)]\s*'), ''))
          .where((s) => s.isNotEmpty)
          .toList();
      final steps = rawSteps.isNotEmpty
          ? rawSteps
          : [
              'Sơ chế sạch các nguyên liệu tươi ngon theo đúng chuẩn địa phương.',
              'Chế biến và nêm nếm gia vị hài hòa giữ trọn hương vị đặc trưng.',
              'Trình bày ra đĩa/tô và thưởng thức cùng rau sống hoặc nước chấm.',
            ];

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Nguyên liệu chính
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.soup_kitchen_rounded, color: Color(0xFF28613F), size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'Nguyên liệu chính',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: titleColor,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => IngredientsRecipeScreen(food: food)),
                  );
                },
                child: const Text(
                  'Xem chi tiết >',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF28613F),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 0; i < ingredientLines.length; i++) ...[
                      _buildBulletItem(ingredientLines[i], isDark),
                      if (i < ingredientLines.length - 1) const SizedBox(height: 6),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 95,
                  height: 65,
                  child: Image.asset(
                    'assets/images/detail_ing_photo.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: const Color(0xFFE8F1E5),
                      child: const Icon(Icons.image_outlined, color: Color(0xFF28613F)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 2. Cách chế biến
          Row(
            children: [
              const Icon(Icons.outdoor_grill_rounded, color: Color(0xFF28613F), size: 22),
              const SizedBox(width: 8),
              Text(
                'Cách chế biến',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: titleColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 0; i < steps.length; i++) ...[
                      _buildStepItem(i + 1, steps[i], isDark),
                      if (i < steps.length - 1) const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 95,
                  height: 65,
                  child: Image.asset(
                    'assets/images/detail_cook_photo.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: const Color(0xFFE8F1E5),
                      child: const Icon(Icons.image_outlined, color: Color(0xFF28613F)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    } else if (_selectedTab == 1) {
      // TAB 1: LỊCH SỬ & VĂN HÓA
      final originText = (food.originHistory != null && food.originHistory!.trim().isNotEmpty)
          ? food.originHistory!
          : '${food.name} có nguồn gốc lâu đời gắn liền với quá trình khai hoang và đời sống sinh hoạt của cộng đồng các dân tộc vùng sông nước Đồng bằng sông Cửu Long (${food.provinceName ?? "Miền Tây"}).';
      final cultureText = (food.culturalSignificance != null && food.culturalSignificance!.trim().isNotEmpty)
          ? food.culturalSignificance!
          : 'Món ăn mang đậm dấu ấn giao lưu văn hóa ẩm thực giữa cộng đồng Kinh, Khmer và Hoa tại Nam Bộ, thể hiện sự trù phú của sản vật thiên nhiên và lòng hiếu khách phương Nam.';
      final servingText = (food.servingStyle != null && food.servingStyle!.trim().isNotEmpty)
          ? food.servingStyle!
          : 'Thưởng thức khi còn nóng, kết hợp cùng các loại rau đồng tươi xanh và nước chấm đặc trưng của địa phương.';

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Cultural Identity Header Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF79543A), Color(0xFF5D3F2A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF79543A).withOpacity(0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.temple_buddhist_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        food.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (food.khmerName != null && food.khmerName!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Tên Khmer: ${food.khmerName}',
                          style: const TextStyle(
                            color: Color(0xFFFDE6C4),
                            fontSize: 12.5,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        '${food.provinceName ?? "ĐBSCL"} • ${food.isKhmerSpecialty ? "Di sản Khmer Nam Bộ" : (food.categoryName ?? "Đặc sản Nam Bộ")}',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.85),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 2. Lịch sử & Nguồn gốc xuất xứ
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? 0.15 : 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF28613F).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.history_edu_rounded, color: Color(0xFF28613F), size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Lịch sử & Nguồn gốc xuất xứ',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: titleColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  originText,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: bodyColor,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. Giá trị văn hóa & Ý nghĩa cộng đồng
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF253327) : const Color(0xFFFAF1E8),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF79543A).withOpacity(0.18)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF39A35).withOpacity(0.18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.diversity_3_rounded, color: Color(0xFF79543A), size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Giá trị văn hóa truyền thống',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: titleColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  cultureText,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: bodyColor,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 4. Cách thưởng thức & Dịp lễ hội
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E3326) : const Color(0xFFF0F7F2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF28613F).withOpacity(0.15)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.room_service_rounded, color: Color(0xFF28613F), size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Nét đặc sắc khi thưởng thức',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: titleColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  servingText,
                  style: TextStyle(fontSize: 13, color: bodyColor, height: 1.5),
                ),
                if (food.priceRange != null && food.priceRange!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.payments_outlined, color: Color(0xFFF39A35), size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Giá tham khảo: ${food.priceRange}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: titleColor,
                        ),
                      ),
                    ],
                  ),
                ],
                if (food.isKhmerSpecialty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF14241B) : Colors.white.withOpacity(0.85),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF39A35).withOpacity(0.35)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.stars_rounded, color: Color(0xFFF39A35), size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Món ăn gắn liền với các lễ hội truyền thống của đồng bào Khmer Nam Bộ như Tết Chol Chnam Thmay, Lễ Sen Dolta và Hội cúng trăng Ok Om Bok.',
                            style: TextStyle(
                              fontSize: 12,
                              color: bodyColor,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Full-page cultural view link
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => OriginCultureScreen(food: food)),
                );
              },
              icon: const Icon(Icons.auto_stories_rounded, size: 18, color: Color(0xFF28613F)),
              label: const Text(
                'Mở trang Nguồn gốc & Văn hóa đầy đủ',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF28613F),
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                side: BorderSide(color: const Color(0xFF28613F).withOpacity(0.45)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      );
    } else {
      // TAB 2: MÓN ĂN LIÊN QUAN
      final allFoods = context.watch<FoodProvider>().allFoods;
      final candidates = allFoods.where((f) => f.id != food.id).toList();
      candidates.sort((a, b) {
        int score(FoodModel item) {
          int s = 0;
          if (food.provinceId != null && item.provinceId == food.provinceId) s += 3;
          if (food.categoryId != null && item.categoryId == food.categoryId) s += 2;
          if (item.isKhmerSpecialty == food.isKhmerSpecialty) s += 1;
          return s;
        }

        return score(b).compareTo(score(a));
      });

      final sameProvinceCount = food.provinceId == null
          ? 0
          : candidates.where((f) => f.provinceId == food.provinceId).length;
      final sameCategoryCount = food.categoryId == null
          ? 0
          : candidates.where((f) => f.categoryId == food.categoryId).length;
      final khmerCount = candidates.where((f) => f.isKhmerSpecialty).length;

      final List<Map<String, dynamic>> relatedFilters = [
        {'id': 0, 'label': 'Phù hợp nhất'},
        if (sameProvinceCount > 0 && food.provinceName != null)
          {'id': 1, 'label': '${food.provinceName} ($sameProvinceCount)'},
        if (sameCategoryCount > 0 && food.categoryName != null)
          {'id': 2, 'label': 'Cùng loại ($sameCategoryCount)'},
        if (khmerCount > 0)
          {'id': 3, 'label': 'Khmer ($khmerCount)'},
      ];

      final activeFilterIds = relatedFilters.map((e) => e['id'] as int).toSet();
      final effectiveFilter = activeFilterIds.contains(_relatedFilter) ? _relatedFilter : 0;

      List<FoodModel> filteredCandidates = candidates;
      if (effectiveFilter == 1 && food.provinceId != null) {
        filteredCandidates = candidates.where((f) => f.provinceId == food.provinceId).toList();
      } else if (effectiveFilter == 2 && food.categoryId != null) {
        filteredCandidates = candidates.where((f) => f.categoryId == food.categoryId).toList();
      } else if (effectiveFilter == 3) {
        filteredCandidates = candidates.where((f) => f.isKhmerSpecialty).toList();
      }
      final related = filteredCandidates.take(6).toList();

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E3326) : const Color(0xFFF3F8F1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? const Color(0xFF2E4B39) : const Color(0xFFDDEBD8),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF294635) : const Color(0xFFE3F0DF),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.restaurant_menu_rounded,
                              color: isDark ? const Color(0xFF6EE7A0) : const Color(0xFF28613F),
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Món ăn liên quan',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: titleColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RelatedFoodsScreen(foodId: food.id, foodName: food.name),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF28613F) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF3B7A54)
                                : const Color(0xFF28613F).withOpacity(0.22),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Xem tất cả',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white : const Color(0xFF28613F),
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 15,
                              color: isDark ? Colors.white : const Color(0xFF28613F),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Gợi ý các món đặc sản cùng vùng ${food.provinceName ?? "ĐBSCL"} hoặc hương vị tương đồng',
                  style: TextStyle(
                    fontSize: 12,
                    color: bodyColor,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),

          // Quick filter pills
          if (relatedFilters.length > 1) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: relatedFilters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final item = relatedFilters[idx];
                  final id = item['id'] as int;
                  final selected = effectiveFilter == id;
                  return GestureDetector(
                    onTap: () => setState(() => _relatedFilter = id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFF28613F)
                            : (isDark ? const Color(0xFF1E3326) : Colors.white),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: selected
                              ? const Color(0xFF28613F)
                              : (isDark ? const Color(0xFF2E4B39) : const Color(0xFFE3E9DF)),
                        ),
                      ),
                      child: Text(
                        item['label'] as String,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : (isDark ? Colors.white70 : const Color(0xFF3E4A41)),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

          const SizedBox(height: 12),

          if (related.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                children: [
                  Icon(Icons.explore_outlined, size: 36, color: const Color(0xFF28613F).withOpacity(0.5)),
                  const SizedBox(height: 8),
                  Text(
                    'Chưa có danh sách món ăn liên quan.',
                    style: TextStyle(fontSize: 13.5, color: bodyColor),
                  ),
                ],
              ),
            )
          else ...[
            GridView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 226,
              ),
              itemCount: related.length,
              itemBuilder: (context, index) {
                return FoodCard(food: related[index]);
              },
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RelatedFoodsScreen(foodId: food.id, foodName: food.name),
                    ),
                  );
                },
                icon: Icon(
                  Icons.explore_rounded,
                  size: 18,
                  color: isDark ? const Color(0xFF6EE7A0) : const Color(0xFF28613F),
                ),
                label: Text(
                  'Khám phá thêm (${candidates.length} món)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? const Color(0xFF6EE7A0) : const Color(0xFF28613F),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: BorderSide(
                    color: (isDark ? const Color(0xFF6EE7A0) : const Color(0xFF28613F))
                        .withOpacity(0.45),
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ],
      );
    }
  }

  Widget _buildBulletItem(String text, bool isDark) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Icon(Icons.circle, color: Color(0xFFF39A35), size: 7),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.white70 : const Color(0xFF374151),
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepItem(int stepNumber, String text, bool isDark) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: const BoxDecoration(
            color: Color(0xFFF39A35),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '$stepNumber',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.white70 : const Color(0xFF374151),
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}
