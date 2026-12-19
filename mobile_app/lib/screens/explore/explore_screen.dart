import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../config/api_constants.dart';
import '../../models/food_model.dart';
import '../../models/province_model.dart';
import '../../providers/food_provider.dart';
import '../../providers/favorite_provider.dart';
import '../../widgets/mekong_search_bar.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/notification_bell_button.dart';
import '../food_detail/food_detail_screen.dart';
import '../home/province_foods_screen.dart';
import '../home/featured_foods_screen.dart';
import '../home/filter_sort_dialog.dart';
import '../home/food_list_screen.dart';
import '../profile/profile_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({Key? key}) : super(key: key);

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  int _selectedCategoryIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int? _filterProvId;
  bool? _filterKhmer;
  String _filterSort = 'popular';

  bool get _hasExtraFilter =>
      _filterProvId != null || _filterKhmer != null || _filterSort != 'popular';

  bool get _isSearchingOrFiltering => _searchQuery.isNotEmpty || _hasExtraFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _resetAllFilters() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _selectedCategoryIndex = 0;
      _filterProvId = null;
      _filterKhmer = null;
      _filterSort = 'popular';
    });
  }

  Future<void> _openFilterSheet(List<Map<String, dynamic>> filterChips, int? currentCatId) async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FilterSortDialog(
        updateProvider: false,
        initialCategoryId: currentCatId,
        initialProvinceId: _filterProvId,
        initialKhmer: _filterKhmer,
        initialSortBy: _filterSort,
      ),
    );

    if (result != null && mounted) {
      final newCatId = result['categoryId'] as int?;
      final matchedIdx = newCatId == null
          ? 0
          : filterChips.indexWhere((c) => c['catId'] == newCatId);
      setState(() {
        _selectedCategoryIndex = matchedIdx >= 0 ? matchedIdx : 0;
        _filterProvId = result['provinceId'] as int?;
        _filterKhmer = result['isKhmer'] as bool?;
        _filterSort = (result['sortBy'] as String?) ?? 'popular';
      });
    }
  }

  IconData _categoryIcon(int categoryId) {
    switch (categoryId) {
      case 1:
        return Icons.soup_kitchen_rounded;
      case 2:
        return Icons.bakery_dining_rounded;
      case 3:
        return Icons.temple_buddhist_rounded;
      case 4:
        return Icons.ramen_dining_rounded;
      case 5:
        return Icons.outdoor_grill_rounded;
      case 6:
        return Icons.icecream_rounded;
      default:
        return Icons.restaurant_menu_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final foodProvider = context.watch<FoodProvider>();
    final favProvider = context.watch<FavoriteProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = isDark ? const Color(0xFF14241B) : const Color(0xFFFFFCF5);
    final textColor = isDark ? Colors.white : const Color(0xFF19452D);

    // Build filter chips dynamically from real backend categories
    final categories = foodProvider.categories;
    final List<Map<String, dynamic>> filterChips = [
      {'title': 'Tất cả', 'icon': Icons.restaurant_menu_rounded, 'catId': null},
      ...categories.map((c) => {
            'title': c.name,
            'icon': _categoryIcon(c.id),
            'catId': c.id,
          }),
    ];

    final safeIndex = _selectedCategoryIndex.clamp(0, filterChips.length - 1);
    final selectedCatId = filterChips[safeIndex]['catId'] as int?;
    final selectedLabel = filterChips[safeIndex]['title'] as String;

    // Filtered foods (always source from full catalog so sub-screen filters don't hide items)
    final allFoods = foodProvider.allFoods;
    final featuredList = foodProvider.featuredFoods.isNotEmpty
        ? foodProvider.featuredFoods
        : allFoods.take(4).toList();

    final List<FoodModel> filteredFoods = foodProvider.filterLocalFoods(
      query: _searchQuery,
      categoryId: selectedCatId,
      provinceId: _filterProvId,
      isKhmer: _filterKhmer,
      sortBy: _filterSort,
    );
    final String gridSectionTitle = _searchQuery.isNotEmpty
        ? 'Kết quả tìm kiếm (${filteredFoods.length})'
        : (selectedCatId == null
            ? (_hasExtraFilter
                ? 'Kết quả lọc (${filteredFoods.length})'
                : 'Tất cả đặc sản (${filteredFoods.length})')
            : '$selectedLabel (${filteredFoods.length})');

    final provinces = foodProvider.provinces;

    return Scaffold(
      backgroundColor: bgColor,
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
                    // 1. TOP HEADER: LOGO, GREETING, BELL, AVATAR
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
                                          children: const [
                                            Text(
                                              'Mekong ',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 19,
                                                color: Color(0xFF28613F),
                                              ),
                                            ),
                                            Text(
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
                                      const Text(
                                        'Khám phá ẩm thực Đồng bằng sông Cửu Long',
                                        maxLines: 2,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w500,
                                          color: Color(0xFF555D56),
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

                          // Right: Notification Bell & Avatar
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
                      hasActiveFilter: _hasExtraFilter,
                      onChanged: (val) => setState(() => _searchQuery = val.trim()),
                      onClear: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      onFilterTap: () => _openFilterSheet(filterChips, selectedCatId),
                    ),
                    const SizedBox(height: 16),

                    // ==========================================
                    // 3. CATEGORY FILTER CHIPS (HORIZONTAL PILL + CIRCLE)
                    // ==========================================
                    SizedBox(
                      height: 48,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        scrollDirection: Axis.horizontal,
                        itemCount: filterChips.length,
                        itemBuilder: (context, index) {
                          final item = filterChips[index];
                          final isSelected = safeIndex == index;

                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedCategoryIndex = index;
                              });
                            },
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF28613F)
                                    : (isDark ? const Color(0xFF1E3326) : const Color(0xFFFBF6EE)),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFF28613F)
                                      : (isDark ? const Color(0xFF2A4535) : const Color(0xFFF0E8DC)),
                                  width: 1,
                                ),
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
                                  // Small circle with icon
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? Colors.white.withOpacity(0.2)
                                          : (isDark ? const Color(0xFF14241B) : const Color(0xFFE8F1E5)),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Icon(
                                        item['icon'] as IconData,
                                        size: 16,
                                        color: isSelected
                                            ? Colors.white
                                            : (isDark ? Colors.white70 : const Color(0xFF79543A)),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    item['title'] as String,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                      color: isSelected
                                          ? Colors.white
                                          : (isDark ? Colors.white : const Color(0xFF19452D)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 18),

                    if (!_isSearchingOrFiltering) ...[
                    // ==========================================
                    // 4. "THEO ĐỊA PHƯƠNG" SECTION
                    // ==========================================
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE8F1E5),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.eco_rounded, color: Color(0xFF28613F), size: 18),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Theo địa phương',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: textColor,
                                ),
                              ),
                            ],
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const ProvinceFoodsScreen()),
                              );
                            },
                            child: Row(
                              children: const [
                                Text(
                                  'Xem tất cả',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF28613F),
                                  ),
                                ),
                                SizedBox(width: 4),
                                Icon(Icons.arrow_forward_ios_rounded, size: 13, color: Color(0xFF28613F)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Province Cards Horizontal Scroll
                    SizedBox(
                      height: 155,
                      child: provinces.isNotEmpty
                          ? ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              scrollDirection: Axis.horizontal,
                              itemCount: provinces.length > 6 ? 6 : provinces.length,
                              itemBuilder: (context, index) {
                                final prov = provinces[index];
                                return _buildProvinceCard(context, prov, isDark);
                              },
                            )
                          : _buildDefaultProvinces(context, isDark),
                    ),
                    const SizedBox(height: 20),

                    // ==========================================
                    // 5. "MÓN ĂN NỔI BẬT" SECTION (ONLY WHEN "TẤT CẢ" SELECTED)
                    // ==========================================
                    if (safeIndex == 0) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 24),
                                const SizedBox(width: 8),
                                Text(
                                  'Món ăn nổi bật',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: textColor,
                                  ),
                                ),
                              ],
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const FeaturedFoodsScreen()),
                                );
                              },
                              child: const Row(
                                children: [
                                  Text(
                                    'Xem tất cả',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF28613F),
                                    ),
                                  ),
                                  SizedBox(width: 4),
                                  Icon(Icons.arrow_forward_ios_rounded, size: 13, color: Color(0xFF28613F)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: featuredList.length > 4 ? 4 : featuredList.length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisExtent: 200,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemBuilder: (context, index) {
                            return _buildFoodGridCard(context, featuredList[index], favProvider, isDark);
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // ==========================================
                    // 6. CULTURAL BANNER: KHÁM PHÁ ẨM THỰC KHMER NAM BỘ
                    // ==========================================
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: InkWell(
                        onTap: () {
                          foodProvider.applyPresetFilter(isKhmer: true);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const FoodListScreen(initialTitle: 'Món ăn Khmer'),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFBEFD9), Color(0xFFF7E2BF)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFE8D3AA), width: 1.2),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF79543A).withOpacity(0.08),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              // Left: Culture Icon Container
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF39A35).withOpacity(0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.temple_buddhist_rounded,
                                    color: Color(0xFF79543A),
                                    size: 28,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),

                              // Center Info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Khám phá ẩm thực Khmer Nam Bộ',
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF543926),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    const Text(
                                      'Hương vị độc đáo - Nét văn hóa đặc sắc',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: Color(0xFF79543A),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF543926),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'Tìm hiểu ngay',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          SizedBox(width: 4),
                                          Icon(Icons.arrow_forward_rounded, size: 12, color: Colors.white),
                                        ],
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
                    const SizedBox(height: 22),
                    ],

                    // ==========================================
                    // 7. FULL / FILTERED FOOD CATALOG GRID
                    // ==========================================
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                const Icon(Icons.restaurant_menu_rounded, color: Color(0xFF28613F), size: 22),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    gridSectionTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      color: textColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (_isSearchingOrFiltering)
                            TextButton.icon(
                              onPressed: _resetAllFilters,
                              icon: const Icon(Icons.close_rounded, size: 15),
                              label: const Text('Đặt lại'),
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFF28613F),
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                              ),
                            )
                          else
                            GestureDetector(
                              onTap: () {
                                if (selectedCatId == null) {
                                  foodProvider.resetFilters();
                                } else if (selectedCatId == 3) {
                                  foodProvider.applyPresetFilter(isKhmer: true);
                                } else {
                                  foodProvider.applyPresetFilter(categoryId: selectedCatId);
                                }
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => FoodListScreen(initialTitle: selectedLabel == 'Tất cả' ? 'Tất Cả Đặc Sản' : selectedLabel),
                                  ),
                                );
                              },
                              child: const Row(
                                children: [
                                  Text(
                                    'Xem tất cả',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF28613F),
                                    ),
                                  ),
                                  SizedBox(width: 4),
                                  Icon(Icons.arrow_forward_ios_rounded, size: 13, color: Color(0xFF28613F)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: filteredFoods.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 28),
                                child: Text(
                                  'Chưa có món ăn nào trong nhóm này',
                                  style: TextStyle(color: isDark ? Colors.white60 : AppTheme.textMuted),
                                ),
                              ),
                            )
                          : GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: filteredFoods.length,
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisExtent: 200,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                              itemBuilder: (context, index) {
                                return _buildFoodGridCard(context, filteredFoods[index], favProvider, isDark);
                              },
                            ),
                    ),
                    const SizedBox(height: 36),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // HELPER WIDGETS
  // ==========================================

  Widget _buildProvinceCard(BuildContext context, ProvinceModel prov, bool isDark) {
    return GestureDetector(
      onTap: () {
        final foodProvider = context.read<FoodProvider>();
        foodProvider.applyPresetFilter(provinceId: prov.id);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => FoodListScreen(initialTitle: 'Ẩm thực ${prov.name}'),
          ),
        );
      },
      child: Container(
        width: 130,
        margin: const EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E3326) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? const Color(0xFF2A4535) : const Color(0xFFE5E7EB),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Province Landmark Image
            Container(
              height: 95,
              width: double.infinity,
              color: isDark ? const Color(0xFF14241B) : const Color(0xFFE8F1E5),
              child: Image.network(
                '${ApiConstants.serverOrigin}/uploads/provinces/${prov.slug}.jpg',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Center(
                  child: Icon(
                    Icons.temple_buddhist_rounded,
                    color: const Color(0xFF28613F).withOpacity(0.4),
                    size: 34,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.location_on_rounded, color: Color(0xFFEF4444), size: 14),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          prov.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : const Color(0xFF19452D),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 13),
                      const SizedBox(width: 3),
                      Text(
                        '(${prov.foodsCount > 0 ? prov.foodsCount : 12} món)',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white60 : const Color(0xFF555D56),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultProvinces(BuildContext context, bool isDark) {
    final list = [
      {'name': 'Trà Vinh', 'slug': 'tra-vinh', 'count': 2},
      {'name': 'Sóc Trăng', 'slug': 'soc-trang', 'count': 3},
      {'name': 'Cần Thơ', 'slug': 'can-tho', 'count': 3},
      {'name': 'An Giang', 'slug': 'an-giang', 'count': 4},
    ];

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      scrollDirection: Axis.horizontal,
      itemCount: list.length,
      itemBuilder: (context, index) {
        final item = list[index];
        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProvinceFoodsScreen()),
            );
          },
          child: Container(
            width: 130,
            margin: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E3326) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? const Color(0xFF2A4535) : const Color(0xFFE5E7EB),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 95,
                  width: double.infinity,
                  color: isDark ? const Color(0xFF14241B) : const Color(0xFFE8F1E5),
                  child: Image.network(
                    '${ApiConstants.serverOrigin}/uploads/provinces/${item['slug']}.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Center(
                      child: Icon(
                        Icons.temple_buddhist_rounded,
                        color: const Color(0xFF28613F).withOpacity(0.4),
                        size: 34,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.location_on_rounded, color: Color(0xFFEF4444), size: 14),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              item['name'] as String,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : const Color(0xFF19452D),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 13),
                          const SizedBox(width: 3),
                          Text(
                            '(${item['count']} món)',
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? Colors.white60 : const Color(0xFF555D56),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFoodGridCard(
    BuildContext context,
    FoodModel food,
    FavoriteProvider favProvider,
    bool isDark,
  ) {
    final isFav = favProvider.isFavorite(food.id);

    String imgUrl = food.primaryImage ?? '';
    if (imgUrl.startsWith('/')) {
      imgUrl = '${ApiConstants.serverOrigin}$imgUrl';
    }

    final double rating = (food.id % 5 == 0) ? 4.9 : (food.id % 3 == 0) ? 4.7 : 4.8;
    final String views = food.viewCount > 0 ? '${food.viewCount} lượt' : '120 lượt';

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => FoodDetailScreen(foodId: food.id, initialFood: food),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E3326) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? const Color(0xFF2A4535) : const Color(0xFFE5E7EB),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Stack
            Stack(
              children: [
                Container(
                  height: 110,
                  width: double.infinity,
                  color: isDark ? const Color(0xFF14241B) : const Color(0xFFE8F1E5),
                  child: imgUrl.isNotEmpty
                      ? Image.network(
                          imgUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _buildPlaceholder(),
                        )
                      : _buildPlaceholder(),
                ),

                // Favorite Heart Button
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () => favProvider.toggleFavorite(food),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isFav ? Icons.favorite : Icons.favorite_border_rounded,
                        color: isFav ? Colors.red : const Color(0xFFEF4444),
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Card Body
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      food.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : const Color(0xFF19452D),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded, color: Color(0xFFEF4444), size: 13),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            food.provinceName ?? 'ĐBSCL',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? Colors.white60 : const Color(0xFF555D56),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 14),
                        const SizedBox(width: 3),
                        Text(
                          '$rating ($views)',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isDark ? Colors.white70 : const Color(0xFF374151),
                          ),
                        ),
                      ],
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

  Widget _buildPlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.restaurant_rounded, size: 28, color: const Color(0xFF28613F).withOpacity(0.35)),
          const SizedBox(height: 3),
          Text(
            'Hình món ăn',
            style: TextStyle(
              fontSize: 10,
              color: const Color(0xFF28613F).withOpacity(0.4),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
