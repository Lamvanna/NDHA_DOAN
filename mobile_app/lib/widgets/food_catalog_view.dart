import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/api_constants.dart';
import '../config/app_theme.dart';
import '../models/food_model.dart';
import '../providers/favorite_provider.dart';
import '../screens/food_detail/food_detail_screen.dart';
import '../screens/home/filter_sort_dialog.dart';

class CatalogChipItem {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const CatalogChipItem({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });
}

/// Reusable catalog screen layout matching the Mekong Food AI category & "See all" mockup.
class FoodCatalogView extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<FoodModel> foods;
  final List<CatalogChipItem> chips;
  final bool isLoading;
  final Future<void> Function()? onRefresh;
  final VoidCallback? onReset;
  final String selectedSort;
  final ValueChanged<String>? onSortChanged;
  final Widget? topBanner;
  final bool showChipsBar;

  const FoodCatalogView({
    Key? key,
    required this.title,
    required this.subtitle,
    required this.foods,
    this.chips = const [],
    this.isLoading = false,
    this.onRefresh,
    this.onReset,
    this.selectedSort = 'popular',
    this.onSortChanged,
    this.topBanner,
    this.showChipsBar = false,
  }) : super(key: key);

  @override
  State<FoodCatalogView> createState() => _FoodCatalogViewState();
}

class _FoodCatalogViewState extends State<FoodCatalogView> {
  bool _isGridView = true;
  late String _localSort;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _localSort = widget.selectedSort;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant FoodCatalogView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedSort != widget.selectedSort) {
      _localSort = widget.selectedSort;
    }
  }

  List<FoodModel> get _sortedFoods {
    Iterable<FoodModel> filtered = widget.foods;
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      filtered = filtered.where((f) =>
          f.name.toLowerCase().contains(q) ||
          (f.khmerName != null && f.khmerName!.toLowerCase().contains(q)) ||
          (f.provinceName != null && f.provinceName!.toLowerCase().contains(q)) ||
          f.shortDescription.toLowerCase().contains(q));
    }
    final list = List<FoodModel>.from(filtered);
    if (widget.onSortChanged != null && _searchQuery.isEmpty) {
      return list;
    }
    if (_localSort == 'name_asc') {
      list.sort((a, b) => a.name.compareTo(b.name));
    } else if (_localSort == 'new') {
      list.sort((a, b) => b.id.compareTo(a.id));
    } else {
      list.sort((a, b) => b.viewCount.compareTo(a.viewCount));
    }
    return list;
  }

  void _changeSort(String value) {
    setState(() => _localSort = value);
    widget.onSortChanged?.call(value);
  }

  void _openFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const FilterSortDialog(),
    );
  }

  void _openSortSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeSort = widget.onSortChanged != null ? widget.selectedSort : _localSort;
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E3326) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sắp xếp món ăn',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF19452D),
                ),
              ),
              const SizedBox(height: 10),
              _buildSortOption(ctx, 'Phổ biến nhất', 'popular', activeSort),
              _buildSortOption(ctx, 'Mới cập nhật', 'new', activeSort),
              _buildSortOption(ctx, 'Tên A - Z', 'name_asc', activeSort),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSortOption(BuildContext ctx, String label, String value, String activeSort) {
    final selected = activeSort == value;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
        color: selected ? const Color(0xFF28613F) : Colors.grey,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          color: selected ? const Color(0xFF28613F) : null,
        ),
      ),
      onTap: () {
        Navigator.pop(ctx);
        _changeSort(value);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF14241B) : const Color(0xFFFFFCF5);
    final textColor = isDark ? Colors.white : const Color(0xFF19452D);
    final mutedColor = isDark ? const Color(0xFFA5B2A8) : const Color(0xFF555D56);
    final items = _sortedFoods;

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
                // ==========================================
                // 1. TOP NAV + CENTERED TITLE + VIEW TOGGLE
                // ==========================================
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E3326) : Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark ? const Color(0xFF2E4B39) : const Color(0xFFE3E7DF),
                            ),
                          ),
                          child: Icon(Icons.arrow_back_rounded, color: textColor, size: 20),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.title,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: textColor,
                                letterSpacing: -0.2,
                              ),
                            ),
                            Text(
                              '${items.length} món đặc sản',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: mutedColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () => setState(() => _isGridView = !_isGridView),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E3326) : Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark ? const Color(0xFF2E4B39) : const Color(0xFFE3E7DF),
                            ),
                          ),
                          child: Icon(
                            _isGridView ? Icons.view_agenda_outlined : Icons.grid_view_rounded,
                            color: isDark ? const Color(0xFF6EE7A0) : const Color(0xFF28613F),
                            size: 19,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ==========================================
                // 2. UNIFIED SEARCH + FILTER CAPSULE
                // ==========================================
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.fromLTRB(6, 5, 5, 5),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E3326) : Colors.white,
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
                              hintText: 'Tìm trong ${widget.title.toLowerCase()}...',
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
                        GestureDetector(
                          onTap: widget.onSortChanged != null ? _openFilterSheet : _openSortSheet,
                          child: Container(
                            height: 34,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF263E30) : const Color(0xFFEAF4E8),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Center(
                              child: Icon(
                                Icons.tune_rounded,
                                size: 17,
                                color: isDark ? const Color(0xFF6EE7A0) : const Color(0xFF28613F),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ==========================================
                // 3. HORIZONTAL PILL FILTER CHIPS (OPTIONAL)
                // ==========================================
                if (widget.showChipsBar && widget.chips.isNotEmpty) ...[
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: widget.chips.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final chip = widget.chips[index];
                        return GestureDetector(
                          onTap: chip.onTap,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: chip.isSelected
                                  ? const Color(0xFF28613F)
                                  : (isDark ? const Color(0xFF1E3326) : Colors.white),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: chip.isSelected
                                    ? const Color(0xFF28613F)
                                    : (isDark ? const Color(0xFF2E4B39) : const Color(0xFFE3E7DF)),
                                width: 1,
                              ),
                              boxShadow: chip.isSelected
                                  ? [
                                      BoxShadow(
                                        color: const Color(0xFF28613F).withOpacity(0.22),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Center(
                              child: Text(
                                chip.label,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: chip.isSelected ? FontWeight.w700 : FontWeight.w500,
                                  color: chip.isSelected
                                      ? Colors.white
                                      : (isDark ? Colors.white70 : const Color(0xFF374151)),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                if (widget.topBanner != null) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: widget.topBanner!,
                  ),
                ],

                // ==========================================
                // 4. FOOD GRID / LIST CONTENT
                // ==========================================
                Expanded(
                  child: RefreshIndicator(
                    color: AppTheme.primaryGreen,
                    onRefresh: widget.onRefresh ?? () async {},
                    child: widget.isLoading
                        ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryGreen))
                        : items.isEmpty
                            ? _buildEmptyState(textColor, mutedColor)
                            : _isGridView
                                ? GridView.builder(
                                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      crossAxisSpacing: 12,
                                      mainAxisSpacing: 12,
                                      mainAxisExtent: 204,
                                    ),
                                    itemCount: items.length,
                                    itemBuilder: (context, index) {
                                      return _buildCatalogGridCard(items[index], isDark, textColor, mutedColor);
                                    },
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                                    itemCount: items.length,
                                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                                    itemBuilder: (context, index) {
                                      return _buildCatalogListCard(items[index], isDark, textColor, mutedColor);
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

  Widget _buildEmptyState(Color textColor, Color mutedColor) {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.restaurant_outlined, size: 68, color: const Color(0xFF28613F).withOpacity(0.35)),
              const SizedBox(height: 14),
              Text(
                'Không tìm thấy món ăn phù hợp',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor),
              ),
              const SizedBox(height: 6),
              Text(
                'Hãy thử thay đổi bộ lọc hoặc xem lại toàn bộ món ăn.',
                textAlign: TextAlign.center,
                style: TextStyle(color: mutedColor, fontSize: 13),
              ),
              if (widget.onReset != null) ...[
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: widget.onReset,
                  icon: const Icon(Icons.refresh_rounded, size: 18, color: Colors.white),
                  label: const Text('Xem tất cả món ăn', style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF28613F),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _shortCategoryTag(FoodModel food) {
    final cat = food.categoryName ?? '';
    if (cat.contains('Bún') || cat.contains('Nước')) return 'Món nước';
    if (cat.contains('Bánh')) return 'Bánh ngon';
    if (cat.contains('Lẩu') || cat.contains('Canh')) return 'Món lẩu';
    if (cat.contains('Nướng')) return 'Món nướng';
    if (cat.contains('Chè')) return 'Tráng miệng';
    if (food.isKhmerSpecialty) return 'Đặc sản';
    return 'Món chính';
  }

  Widget _buildCatalogGridCard(
    FoodModel food,
    bool isDark,
    Color textColor,
    Color mutedColor,
  ) {
    final favProvider = context.watch<FavoriteProvider>();
    final isFav = favProvider.isFavorite(food.id);
    final rating = (food.id % 5 == 0) ? 4.9 : (food.id % 3 == 0) ? 4.7 : 4.8;
    final viewsText = food.viewCount > 0 ? '${food.viewCount} lượt' : '120 lượt';

    String imgUrl = food.primaryImage ?? '';
    if (imgUrl.startsWith('/')) {
      imgUrl = '${ApiConstants.serverOrigin}$imgUrl';
    }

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
            color: isDark ? const Color(0xFF2E4B39) : const Color(0xFFE7ECE4),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black26 : const Color(0xFF19452D).withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image + Heart button
            Stack(
              children: [
                Container(
                  height: 114,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF14241B) : const Color(0xFFF3F7F1),
                    border: Border(
                      bottom: BorderSide(
                        color: isDark ? const Color(0xFF2A4535) : const Color(0xFFEDF2EA),
                      ),
                    ),
                  ),
                  child: imgUrl.isNotEmpty
                      ? Image.network(
                          imgUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _imagePlaceholder(),
                        )
                      : _imagePlaceholder(),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap: () => favProvider.toggleFavorite(food),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E3326).withOpacity(0.92) : Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.12),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          color: isFav ? const Color(0xFFEF4444) : const Color(0xFF6B7280),
                          size: 16,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Body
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
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded, size: 12.5, color: Color(0xFF43A047)),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            food.provinceName ?? 'ĐBSCL',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11, color: mutedColor),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, size: 14, color: Color(0xFFF59E0B)),
                        const SizedBox(width: 2),
                        Text(
                          rating.toStringAsFixed(1),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: isDark ? Colors.white : const Color(0xFF374151),
                          ),
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            '($viewsText)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 10, color: mutedColor),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF2D251C) : const Color(0xFFFAF0DC),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _shortCategoryTag(food),
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: isDark ? const Color(0xFFF3B768) : const Color(0xFF8C5A2B),
                            ),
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

  Widget _buildCatalogListCard(
    FoodModel food,
    bool isDark,
    Color textColor,
    Color mutedColor,
  ) {
    final favProvider = context.watch<FavoriteProvider>();
    final isFav = favProvider.isFavorite(food.id);
    final rating = (food.id % 5 == 0) ? 4.9 : (food.id % 3 == 0) ? 4.7 : 4.8;
    final viewsText = food.viewCount > 0 ? '${food.viewCount} lượt' : '120 lượt';

    String imgUrl = food.primaryImage ?? '';
    if (imgUrl.startsWith('/')) {
      imgUrl = '${ApiConstants.serverOrigin}$imgUrl';
    }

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
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E3326) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? const Color(0xFF2E4B39) : const Color(0xFFE7ECE4),
          ),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black26 : const Color(0xFF19452D).withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 98,
                height: 84,
                color: isDark ? const Color(0xFF14241B) : const Color(0xFFF3F7F1),
                child: imgUrl.isNotEmpty
                    ? Image.network(
                        imgUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _imagePlaceholder(),
                      )
                    : _imagePlaceholder(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          food.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: textColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF2D251C) : const Color(0xFFFAF0DC),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _shortCategoryTag(food),
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: isDark ? const Color(0xFFF3B768) : const Color(0xFF8C5A2B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on_rounded, size: 13, color: Color(0xFF43A047)),
                      const SizedBox(width: 4),
                      Text(
                        food.provinceName ?? 'ĐBSCL',
                        style: TextStyle(fontSize: 11.5, color: mutedColor),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, size: 15, color: Color(0xFFF59E0B)),
                          const SizedBox(width: 3),
                          Text(
                            '${rating.toStringAsFixed(1)} ($viewsText)',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white70 : const Color(0xFF374151),
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () => favProvider.toggleFavorite(food),
                        child: Icon(
                          isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          color: isFav ? const Color(0xFFEF4444) : Colors.grey,
                          size: 20,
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

  Widget _imagePlaceholder() {
    return Center(
      child: Icon(
        Icons.restaurant_rounded,
        size: 32,
        color: AppTheme.primaryGreen.withOpacity(0.4),
      ),
    );
  }
}
