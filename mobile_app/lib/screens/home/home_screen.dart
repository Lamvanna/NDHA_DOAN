import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../providers/food_provider.dart';
import '../../widgets/food_card.dart';
import '../../widgets/mekong_search_bar.dart';
import '../../widgets/section_header.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/notification_bell_button.dart';
import '../ai_recognition/ai_center_screen.dart';
import 'categories_screen.dart';
import 'province_foods_screen.dart';
import 'featured_foods_screen.dart';
import 'food_list_screen.dart';
import '../profile/profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  bool get _isSearching => _searchQuery.isNotEmpty;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resetInlineSearch() {
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  @override
  Widget build(BuildContext context) {
    final foodProvider = context.watch<FoodProvider>();

    final featured = foodProvider.featuredFoods;
    final khmerDishes = foodProvider.khmerFoods;
    final popular = foodProvider.popularFoods;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filteredResults = _isSearching
        ? foodProvider.filterLocalFoods(query: _searchQuery)
        : const [];

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF14241B) : const Color(0xFFFFFCF5),
      body: Stack(
        children: [
          // Soft decorative green wash at top-right
          Positioned(
            top: -20,
            right: -20,
            child: IgnorePointer(
              child: Container(
                width: 260,
                height: 150,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.7, -0.6),
                    radius: 1.1,
                    colors: [
                      const Color(0xFFCDE2D1).withOpacity(isDark ? 0.15 : 0.45),
                      const Color(0xFFE2EFE4).withOpacity(isDark ? 0.05 : 0.2),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: RefreshIndicator(
              color: AppTheme.primaryGreen,
              onRefresh: () => foodProvider.loadInitialData(),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),

                // ==========================================
                // 1. TOP HEADER: LOGO PLACEHOLDER, NOTIFICATIONS, AVATAR PLACEHOLDER
                // ==========================================
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Left: App Logo & Slogan
                      Expanded(
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.asset(
                                'assets/images/Logo.png',
                                width: 54,
                                height: 54,
                                fit: BoxFit.contain,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Row(
                                      children: [
                                        Text(
                                          'Mekong ',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 19,
                                            color: isDark ? const Color(0xFF6EE7A0) : const Color(0xFF28613F),
                                          ),
                                        ),
                                        const Text(
                                          'Food AI',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 19,
                                            color: Color(0xFFF39A35),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Khám phá ẩm thực Đồng bằng sông Cửu Long',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w500,
                                      color: isDark ? const Color(0xFFA5B2A8) : const Color(0xFF555D56),
                                      height: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 10),

                      // Right: Notification Bell & User Avatar with Down Arrow
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const NotificationBellButton(),

                          const SizedBox(width: 12),

                          // User Avatar
                          UserAvatar(
                            size: 38,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const ProfileScreen()),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ==========================================
                // 2. INLINE SEARCH & FILTER BAR
                // ==========================================
                MekongSearchBar(
                  controller: _searchController,
                  useCameraButton: true,
                  onChanged: (val) => setState(() => _searchQuery = val.trim()),
                  onClear: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                ),
                const SizedBox(height: 16),

                if (_isSearching) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Kết quả (${filteredResults.length} món)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : const Color(0xFF19452D),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _resetInlineSearch,
                          icon: const Icon(Icons.close_rounded, size: 16),
                          label: const Text('Đặt lại'),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF28613F),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (filteredResults.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 54,
                              color: isDark ? Colors.white38 : Colors.grey.shade400,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Không tìm thấy món ăn phù hợp',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: isDark ? Colors.white : const Color(0xFF19452D),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Thử từ khóa khác hoặc bấm Đặt lại để xem toàn bộ.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: isDark ? Colors.white60 : AppTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: filteredResults.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          mainAxisExtent: 220,
                        ),
                        itemBuilder: (context, index) {
                          return FoodCard(food: filteredResults[index]);
                        },
                      ),
                    ),
                  const SizedBox(height: 32),
                ] else ...[

                // ==========================================
                // 3. FEATURED HERO CAROUSEL BANNER
                // ==========================================
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18),
                  child: _HeroBannerCarousel(),
                ),
                const SizedBox(height: 16),

                // ==========================================
                // 4. AI RECOGNITION ACTION BANNER
                // ==========================================
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const AICenterScreen()));
                      },
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1F5436), Color(0xFF2B6F46), Color(0xFF429855)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.18),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF28613F).withOpacity(0.32),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                            BoxShadow(
                              color: Colors.black.withOpacity(0.06),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          children: [
                            // Subtle ambient glow circles for depth
                            Positioned(
                              top: -24,
                              right: 28,
                              child: Container(
                                width: 88,
                                height: 88,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withOpacity(0.07),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: -30,
                              left: -14,
                              child: Container(
                                width: 92,
                                height: 92,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFFFFD54F).withOpacity(0.08),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              child: Row(
                                children: [
                                  // Left Scan Frame & Camera Icon
                                  Container(
                                    width: 54,
                                    height: 54,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.16),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.35),
                                        width: 1.2,
                                      ),
                                    ),
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Icon(
                                          Icons.center_focus_weak_rounded,
                                          color: Colors.white.withOpacity(0.75),
                                          size: 40,
                                        ),
                                        const Icon(
                                          Icons.camera_enhance_rounded,
                                          color: Colors.white,
                                          size: 21,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 14),

                                  // Center Title & Subtitle
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Row(
                                            children: const [
                                              Text(
                                                'Nhận dạng món ăn bằng ',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w700,
                                                  letterSpacing: 0.1,
                                                ),
                                              ),
                                              Text(
                                                'AI',
                                                style: TextStyle(
                                                  color: Color(0xFFFFD54F),
                                                  fontSize: 16.5,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                              SizedBox(width: 4),
                                              Icon(
                                                Icons.auto_awesome_rounded,
                                                color: Color(0xFFFFD54F),
                                                size: 15,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            'Chụp hoặc tải ảnh để khám phá món ngon',
                                            maxLines: 1,
                                            style: TextStyle(
                                              color: Colors.white.withOpacity(0.92),
                                              fontSize: 11.8,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),

                                  // Right White Circle Arrow Button
                                  Container(
                                    width: 36,
                                    height: 36,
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
                                    child: const Center(
                                      child: Icon(
                                        Icons.arrow_forward_rounded,
                                        color: Color(0xFF28613F),
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // ==========================================
                // 5. CATEGORY CARDS (DANH MỤC ẨM THỰC)
                // ==========================================
                SizedBox(
                  height: 108,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    scrollDirection: Axis.horizontal,
                    children: [
                      // 1. Món Việt Nam
                      _buildCategoryCard(
                        context,
                        imagePath: 'assets/images/Hình 1.png',
                        icon: Icons.ramen_dining_rounded,
                        title: 'Món Việt Nam',
                        iconColor: const Color(0xFF28613F),
                        iconBg: const Color(0xFFEAF4E8),
                        onTap: () {
                          foodProvider.applyPresetFilter();
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const FoodListScreen(initialTitle: 'Món Việt Nam')),
                          );
                        },
                      ),
                      // 2. Món Khmer
                      _buildCategoryCard(
                        context,
                        imagePath: 'assets/images/Hình 2.png',
                        icon: Icons.temple_buddhist_rounded,
                        title: 'Món Khmer',
                        iconColor: const Color(0xFFB45309),
                        iconBg: const Color(0xFFFEF3E2),
                        onTap: () {
                          foodProvider.applyPresetFilter(isKhmer: true);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const FoodListScreen(initialTitle: 'Món ăn Khmer')),
                          );
                        },
                      ),
                      // 3. Món Nam Bộ
                      _buildCategoryCard(
                        context,
                        imagePath: 'assets/images/Hình 3.png',
                        icon: Icons.set_meal_rounded,
                        title: 'Món Nam Bộ',
                        iconColor: const Color(0xFFC2410C),
                        iconBg: const Color(0xFFFDECE5),
                        onTap: () {
                          foodProvider.applyPresetFilter(isKhmer: false);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const FoodListScreen(initialTitle: 'Món Ăn Nam Bộ')),
                          );
                        },
                      ),
                      // 4. Bánh dân gian
                      _buildCategoryCard(
                        context,
                        imagePath: 'assets/images/Hình 4.png',
                        icon: Icons.cake_rounded,
                        title: 'Bánh dân gian',
                        iconColor: const Color(0xFFD97706),
                        iconBg: const Color(0xFFFEF6E4),
                        onTap: () {
                          foodProvider.applyPresetFilter(categoryId: 2);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const FoodListScreen(initialTitle: 'Bánh Dân Gian')),
                          );
                        },
                      ),
                      // 5. Tất cả
                      _buildCategoryCard(
                        context,
                        imagePath: 'assets/images/Hình 5.png',
                        icon: Icons.grid_view_rounded,
                        title: 'Tất cả',
                        iconColor: const Color(0xFF28613F),
                        iconBg: const Color(0xFFDCECD9),
                        highlightCard: true,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const CategoriesScreen()),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // ==========================================
                // 6. SECTION HEADER: "MÓN ĂN NỔI BẬT"
                // ==========================================
                SectionHeader(
                  title: 'Món ăn nổi bật',
                  icon: Icons.star_rounded,
                  iconColor: const Color(0xFFF59E0B),
                  onSeeAll: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const FeaturedFoodsScreen()),
                    );
                  },
                ),
                const SizedBox(height: 6),

                // ==========================================
                // 7. FEATURED FOOD CARDS (COMPACT 3-ACROSS STYLE)
                // ==========================================
                SizedBox(
                  height: 162,
                  child: featured.isNotEmpty
                      ? ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          scrollDirection: Axis.horizontal,
                          itemCount: featured.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: FoodCard(
                                food: featured[index],
                                isHorizontal: true,
                                width: 136,
                              ),
                            );
                          },
                        )
                      : (!foodProvider.isLoading && foodProvider.errorMessage != null)
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    'Không thể tải dữ liệu món ăn',
                                    style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                                  ),
                                  const SizedBox(height: 8),
                                  ElevatedButton.icon(
                                    onPressed: () => foodProvider.loadInitialData(),
                                    icon: const Icon(Icons.refresh_rounded, size: 18),
                                    label: const Text('Thử lại'),
                                  ),
                                ],
                              ),
                            )
                          : const Center(child: CircularProgressIndicator(color: AppTheme.primaryGreen)),
                ),
                const SizedBox(height: 16),

                // ==========================================
                // 8. MÓN ĂN ĐƯỢC QUAN TÂM
                // ==========================================
                SectionHeader(
                  title: 'Món ăn được quan tâm',
                  icon: Icons.local_fire_department_rounded,
                  iconColor: const Color(0xFFEF4444),
                  onSeeAll: () {
                    foodProvider.applyPresetFilter(sortBy: 'popular');
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const FoodListScreen(initialTitle: 'Món ăn được quan tâm')),
                    );
                  },
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 162,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    scrollDirection: Axis.horizontal,
                    itemCount: popular.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: FoodCard(food: popular[index], isHorizontal: true, width: 136),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),

                // ==========================================
                // 9. ĐẶC SẢN KHMER NAM BỘ
                // ==========================================
                SectionHeader(
                  title: 'Đặc sản Khmer Nam Bộ',
                  icon: Icons.temple_buddhist_rounded,
                  iconColor: const Color(0xFFD97706),
                  onSeeAll: () {
                    foodProvider.applyPresetFilter(isKhmer: true);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const FoodListScreen(initialTitle: 'Món ăn Khmer')),
                    );
                  },
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 162,
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    scrollDirection: Axis.horizontal,
                    itemCount: khmerDishes.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: FoodCard(food: khmerDishes[index], isHorizontal: true, width: 136),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),

                // ==========================================
                // 10. KHÁM PHÁ 13 TỈNH THÀNH ĐBSCL
                // ==========================================
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: InkWell(
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const ProvinceFoodsScreen()));
                    },
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: AppTheme.warmBannerGradient,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppTheme.accentOrange.withOpacity(0.35)),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.accentOrange.withOpacity(0.12),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.map_rounded, color: AppTheme.accentOrange, size: 36),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Khám phá 13 Tỉnh ĐBSCL',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.primaryDark),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Sóc Trăng, Trà Vinh, An Giang, Cần Thơ, Bến Tre...',
                                  style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppTheme.accentOrange),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                ],
              ],
            ),
          ),
        ),
      ),
    ],
  ),
);
  }

  Widget _buildCategoryCard(
    BuildContext context, {
    required String imagePath,
    required IconData icon,
    required String title,
    required Color iconColor,
    required Color iconBg,
    required VoidCallback onTap,
    bool highlightCard = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 94,
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
        decoration: BoxDecoration(
          color: highlightCard
              ? (isDark ? const Color(0xFF233D2D) : const Color(0xFFF0F7EE))
              : (isDark ? const Color(0xFF1E3326) : Colors.white),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: highlightCard
                ? const Color(0xFF28613F).withOpacity(0.22)
                : (isDark ? const Color(0xFF2A4535) : const Color(0xFFE7ECE4)),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF19452D).withOpacity(isDark ? 0.16 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 54,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: isDark ? iconColor.withOpacity(0.18) : iconBg,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Image.asset(
                imagePath,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Icon(icon, color: iconColor, size: 24),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : const Color(0xFF19452D),
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroBannerCarousel extends StatefulWidget {
  const _HeroBannerCarousel();

  @override
  State<_HeroBannerCarousel> createState() => _HeroBannerCarouselState();
}

class _HeroBannerCarouselState extends State<_HeroBannerCarousel> {
  static const List<String> _banners = [
    'assets/images/Banner 1.png',
    'assets/images/banner 2.png',
    'assets/images/Banner 3.png',
  ];

  late final PageController _pageController;
  Timer? _autoSlideTimer;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _autoSlideTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final next = (_currentIndex + 1) % _banners.length;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 150,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF28613F).withOpacity(0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: PageView.builder(
        controller: _pageController,
        itemCount: _banners.length,
        onPageChanged: (index) {
          _currentIndex = index;
        },
        itemBuilder: (context, index) {
          return Image.asset(
            _banners[index],
            width: double.infinity,
            height: 150,
            fit: BoxFit.fill,
          );
        },
      ),
    );
  }
}
