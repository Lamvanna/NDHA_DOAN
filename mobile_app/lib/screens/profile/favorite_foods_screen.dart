import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/api_constants.dart';
import '../../config/app_theme.dart';
import '../../models/food_model.dart';
import '../../providers/favorite_provider.dart';
import '../../widgets/notification_bell_button.dart';
import '../../widgets/user_avatar.dart';
import '../food_detail/food_detail_screen.dart';
import '../home/food_list_screen.dart';
import 'profile_screen.dart';

class FavoriteFoodsScreen extends StatefulWidget {
  const FavoriteFoodsScreen({Key? key}) : super(key: key);

  @override
  State<FavoriteFoodsScreen> createState() => _FavoriteFoodsScreenState();
}

class _FavoriteFoodsScreenState extends State<FavoriteFoodsScreen> {
  String _searchQuery = '';
  int _selectedFilterIndex = 0;
  final TextEditingController _searchController = TextEditingController();

  final List<Map<String, dynamic>> _filters = const [
    {'label': 'Tất cả', 'icon': Icons.favorite_rounded},
    {'label': 'Đặc sản Khmer', 'icon': Icons.temple_buddhist_rounded},
    {'label': 'Món nước', 'icon': Icons.soup_kitchen_rounded},
    {'label': 'Bánh dân gian', 'icon': Icons.cake_rounded},
    {'label': 'Món lẩu', 'icon': Icons.ramen_dining_rounded},
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<FoodModel> _applyFilters(List<FoodModel> items) {
    return items.where((f) {
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchSearch = f.name.toLowerCase().contains(q) ||
            (f.khmerName != null && f.khmerName!.toLowerCase().contains(q)) ||
            (f.provinceName != null && f.provinceName!.toLowerCase().contains(q));
        if (!matchSearch) return false;
      }

      if (_selectedFilterIndex == 1) {
        return f.isKhmerSpecialty || f.categoryId == 3;
      } else if (_selectedFilterIndex == 2) {
        final n = f.name.toLowerCase();
        return f.categoryId == 1 ||
            n.contains('bún') ||
            n.contains('hủ tiếu') ||
            n.contains('cháo') ||
            n.contains('canh');
      } else if (_selectedFilterIndex == 3) {
        final n = f.name.toLowerCase();
        return f.categoryId == 2 || f.categoryId == 6 || n.contains('bánh') || n.contains('chè');
      } else if (_selectedFilterIndex == 4) {
        final n = f.name.toLowerCase();
        return f.categoryId == 4 || n.contains('lẩu');
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final favProvider = context.watch<FavoriteProvider>();
    final allFavorites = favProvider.favorites;
    final filteredFavorites = _applyFilters(allFavorites);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF14241B) : const Color(0xFFFFFCF5);
    final cardBg = isDark ? const Color(0xFF1E3326) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF19452D);
    final mutedColor = isDark ? const Color(0xFFA5B2A8) : const Color(0xFF555D56);
    final borderColor = isDark ? const Color(0xFF2E4B39) : const Color(0xFFE9ECE6);

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // Soft top-right decorative green wash
          Positioned(
            top: -20,
            right: -20,
            child: IgnorePointer(
              child: Container(
                width: 240,
                height: 150,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.7, -0.6),
                    radius: 1.1,
                    colors: [
                      const Color(0xFFCDE2D1).withOpacity(isDark ? 0.14 : 0.45),
                      const Color(0xFFE2EFE4).withOpacity(isDark ? 0.04 : 0.2),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 10),

                // Top Brand Header (đồng bộ Trang chủ & Khám phá)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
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
                                            color: isDark
                                                ? const Color(0xFF6EE7A0)
                                                : const Color(0xFF28613F),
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
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w500,
                                      color: mutedColor,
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
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const NotificationBellButton(),
                          const SizedBox(width: 12),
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

                // Favorites Section Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 14, 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            if (Navigator.canPop(context)) ...[
                              InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: () => Navigator.pop(context),
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 8, top: 4, bottom: 4),
                                  child: Icon(
                                    Icons.arrow_back_rounded,
                                    color: textColor,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ],
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF3B1E1E)
                                    : const Color(0xFFFEECEB),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Icon(
                                Icons.favorite_rounded,
                                color: Color(0xFFEF4444),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Món Ăn Yêu Thích',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: textColor,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  Text(
                                    '${allFavorites.length} món đặc sản đã lưu',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: mutedColor,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.refresh_rounded,
                          color: isDark ? Colors.white70 : const Color(0xFF28613F),
                        ),
                        tooltip: 'Làm mới',
                        onPressed: () => favProvider.loadFavorites(),
                      ),
                    ],
                  ),
                ),

                // Unified Search & Filter Capsule
                if (allFavorites.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Container(
                      height: 46,
                      padding: const EdgeInsets.fromLTRB(6, 5, 5, 5),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: isDark ? const Color(0xFF335541) : const Color(0xFFE3E9DF),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF19452D).withOpacity(isDark ? 0.18 : 0.06),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 8, right: 6),
                            child: Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: isDark ? const Color(0xFF6EE7A0) : const Color(0xFF28613F),
                            ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              style: TextStyle(fontSize: 13.5, color: textColor),
                              onChanged: (val) => setState(() => _searchQuery = val.trim()),
                              decoration: InputDecoration(
                                hintText: 'Tìm món yêu thích...',
                                hintStyle: TextStyle(color: mutedColor, fontSize: 13),
                                filled: false,
                                isDense: true,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                                suffixIcon: _searchQuery.isNotEmpty
                                    ? IconButton(
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                        icon: Icon(Icons.close_rounded, size: 17, color: mutedColor),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() => _searchQuery = '');
                                        },
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 22,
                            margin: const EdgeInsets.symmetric(horizontal: 6),
                            color: isDark ? const Color(0xFF2E4B39) : const Color(0xFFE7ECE4),
                          ),

                          // Integrated Filter Pill inside Search Bar
                          PopupMenuButton<int>(
                            initialValue: _selectedFilterIndex,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            color: cardBg,
                            onSelected: (index) => setState(() => _selectedFilterIndex = index),
                            itemBuilder: (context) => List.generate(_filters.length, (index) {
                              final item = _filters[index];
                              final selected = _selectedFilterIndex == index;
                              return PopupMenuItem<int>(
                                value: index,
                                child: Row(
                                  children: [
                                    Icon(
                                      item['icon'] as IconData,
                                      size: 18,
                                      color: selected ? const Color(0xFF28613F) : mutedColor,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        item['label'] as String,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                                          color: selected ? const Color(0xFF28613F) : textColor,
                                        ),
                                      ),
                                    ),
                                    if (selected)
                                      const Icon(Icons.check_rounded, size: 18, color: Color(0xFF28613F)),
                                  ],
                                ),
                              );
                            }),
                            child: Container(
                              height: 34,
                              padding: EdgeInsets.symmetric(
                                horizontal: _selectedFilterIndex == 0 ? 10 : 11,
                              ),
                              decoration: BoxDecoration(
                                color: _selectedFilterIndex == 0
                                    ? (isDark ? const Color(0xFF263E30) : const Color(0xFFEAF4E8))
                                    : const Color(0xFF28613F),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _selectedFilterIndex == 0
                                        ? Icons.tune_rounded
                                        : (_filters[_selectedFilterIndex]['icon'] as IconData),
                                    size: 16,
                                    color: _selectedFilterIndex == 0
                                        ? (isDark ? const Color(0xFF6EE7A0) : const Color(0xFF28613F))
                                        : Colors.white,
                                  ),
                                  if (_selectedFilterIndex != 0) ...[
                                    const SizedBox(width: 5),
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: 92),
                                      child: Text(
                                        _filters[_selectedFilterIndex]['label'] as String,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    const Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Content List / Empty State
                Expanded(
                  child: RefreshIndicator(
                    color: AppTheme.primaryGreen,
                    onRefresh: () => favProvider.loadFavorites(),
                    child: favProvider.isLoading
                        ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryGreen))
                        : allFavorites.isEmpty
                            ? _buildEmptyState(context, isDark, textColor, mutedColor)
                            : filteredFavorites.isEmpty
                                ? ListView(
                                    physics: const AlwaysScrollableScrollPhysics(),
                                    children: [
                                      const SizedBox(height: 80),
                                      Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.search_off_rounded, size: 54, color: mutedColor),
                                          const SizedBox(height: 12),
                                          Text(
                                            'Không tìm thấy món phù hợp',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14.5,
                                              color: textColor,
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          TextButton(
                                            onPressed: () {
                                              _searchController.clear();
                                              setState(() {
                                                _searchQuery = '';
                                                _selectedFilterIndex = 0;
                                              });
                                            },
                                            child: const Text('Xem tất cả món đã lưu'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                                    itemCount: filteredFavorites.length + 1,
                                    itemBuilder: (context, index) {
                                      if (index == filteredFavorites.length) {
                                        return _buildExploreMoreBanner(
                                          context,
                                          isDark,
                                          textColor,
                                          mutedColor,
                                        );
                                      }
                                      return _buildHorizontalFavoriteCard(
                                        context,
                                        filteredFavorites[index],
                                        favProvider,
                                        isDark,
                                        cardBg,
                                        borderColor,
                                        textColor,
                                        mutedColor,
                                      );
                                    },
                                  ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalFavoriteCard(
    BuildContext context,
    FoodModel food,
    FavoriteProvider favProvider,
    bool isDark,
    Color cardBg,
    Color borderColor,
    Color textColor,
    Color mutedColor,
  ) {
    String imgUrl = food.primaryImage ?? '';
    if (imgUrl.startsWith('/')) {
      imgUrl = '${ApiConstants.serverOrigin}$imgUrl';
    }

    final double rating = (food.id % 5 == 0) ? 4.9 : (food.id % 3 == 0) ? 4.7 : 4.8;
    final String viewsStr = food.viewCount > 0 ? '${food.viewCount} lượt đánh giá' : '120 lượt đánh giá';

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
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Food Image with top-right Heart button
            Stack(
              children: [
                Container(
                  width: 116,
                  height: 108,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF14241B) : const Color(0xFFF3F7F1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: imgUrl.isNotEmpty
                      ? Image.network(
                          imgUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _imagePlaceholder(),
                        )
                      : _imagePlaceholder(),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: GestureDetector(
                    onTap: () => favProvider.toggleFavorite(food),
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E3326).withOpacity(0.92) : Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.14),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.favorite_rounded,
                          color: Color(0xFFEF4444),
                          size: 15,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 12),

            // Right Content (Title, Menu, Location, Short Description, Rating)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          food.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: textColor,
                            letterSpacing: -0.1,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 26,
                        height: 26,
                        child: PopupMenuButton<String>(
                          padding: EdgeInsets.zero,
                          icon: Icon(Icons.more_vert_rounded, size: 19, color: mutedColor),
                          onSelected: (value) {
                            if (value == 'detail') {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => FoodDetailScreen(foodId: food.id, initialFood: food),
                                ),
                              );
                            } else if (value == 'remove') {
                              favProvider.toggleFavorite(food);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'detail',
                              child: Text('Mở món ăn'),
                            ),
                            PopupMenuItem(
                              value: 'remove',
                              child: Text('Bỏ khỏi yêu thích'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF28613F)),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          food.provinceName ?? 'Miền Tây',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: mutedColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    food.shortDescription,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: mutedColor,
                      height: 1.32,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF59E0B)),
                      const SizedBox(width: 3),
                      Text(
                        rating.toStringAsFixed(1),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : const Color(0xFF1F2937),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '($viewsStr)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, color: mutedColor),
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

  Widget _buildExploreMoreBanner(
    BuildContext context,
    bool isDark,
    Color textColor,
    Color mutedColor,
  ) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A2B21) : const Color(0xFFEEF4E9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0xFF2A4535) : const Color(0xFFE0EAD8),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.eco_rounded, size: 22, color: const Color(0xFF4CAF50).withOpacity(0.75)),
              const SizedBox(width: 10),
              Icon(Icons.room_service_outlined, size: 34, color: const Color(0xFF28613F).withOpacity(0.8)),
              const SizedBox(width: 10),
              Icon(Icons.eco_rounded, size: 22, color: const Color(0xFF4CAF50).withOpacity(0.75)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Bạn chưa lưu thêm món ăn nào khác!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 14.5,
              color: textColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Khám phá và lưu những món ăn yêu thích ngay nhé!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: mutedColor,
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FoodListScreen(initialTitle: 'Khám Phá Món Ăn')),
              );
            },
            icon: const Icon(Icons.explore_rounded, size: 18, color: Colors.white),
            label: const Text(
              'Khám phá ngay',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF28613F),
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Center(
      child: Icon(Icons.restaurant_rounded, size: 32, color: AppTheme.primaryGreen.withOpacity(0.35)),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    bool isDark,
    Color textColor,
    Color mutedColor,
  ) {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF3B1E1E) : const Color(0xFFFEECEB),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.favorite_border_rounded, size: 48, color: Color(0xFFEF4444)),
              ),
              const SizedBox(height: 18),
              Text(
                'Chưa có món ăn yêu thích nào',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: textColor),
              ),
              const SizedBox(height: 8),
              Text(
                'Hãy lưu lại những món đặc sản Tây Nam Bộ bạn muốn thử để xem lại bất cứ lúc nào.',
                textAlign: TextAlign.center,
                style: TextStyle(color: mutedColor, fontSize: 13, height: 1.45),
              ),
              const SizedBox(height: 22),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const FoodListScreen(initialTitle: 'Khám Phá Món Ăn')),
                  );
                },
                icon: const Icon(Icons.explore_rounded, size: 18, color: Colors.white),
                label: const Text('Khám Phá Món Ăn Ngay', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF28613F),
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
