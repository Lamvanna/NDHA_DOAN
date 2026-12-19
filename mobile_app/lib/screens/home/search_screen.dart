import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../providers/food_provider.dart';
import '../../widgets/food_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({Key? key}) : super(key: key);

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  String _selectedTag = 'Tất cả';

  final List<String> _popularTags = [
    'Tất cả',
    'Khmer Nam Bộ',
    'Bún nước lèo',
    'Bánh cống',
    'Mắm bò hóc',
    'Thốt nốt',
    'Lẩu mắm',
    'Bánh tét',
    'Bánh pía',
    'Hủ tiếu',
    'Cá lóc',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final foodProvider = context.watch<FoodProvider>();
    final query = _searchController.text.trim().toLowerCase();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0E1812) : AppTheme.creamWhite;
    final chipBg = isDark ? const Color(0xFF17261D) : Colors.white;
    final chipSelectedBg = isDark ? AppTheme.primaryGreen.withOpacity(0.24) : AppTheme.primaryLight;
    final chipBorder = isDark ? Colors.white12 : Colors.grey.shade300;
    final textColor = isDark ? Colors.white : AppTheme.textDark;
    final mutedColor = isDark ? Colors.white70 : AppTheme.textMuted;

    // Filter foods by name, khmer name, description, ingredients, or flavor profile
    final results = foodProvider.foods.where((f) {
      final matchQuery = query.isEmpty ||
          f.name.toLowerCase().contains(query) ||
          (f.khmerName != null && f.khmerName!.toLowerCase().contains(query)) ||
          f.shortDescription.toLowerCase().contains(query) ||
          f.description.toLowerCase().contains(query) ||
          (f.flavorProfile != null && f.flavorProfile!.toLowerCase().contains(query)) ||
          f.ingredients.any((ing) => ing.name.toLowerCase().contains(query));

      if (_selectedTag == 'Khmer Nam Bộ') {
        return matchQuery && f.isKhmerSpecialty;
      } else if (_selectedTag != 'Tất cả') {
        final tagLower = _selectedTag.toLowerCase();
        return matchQuery && (
          f.name.toLowerCase().contains(tagLower) ||
          f.description.toLowerCase().contains(tagLower) ||
          f.ingredients.any((ing) => ing.name.toLowerCase().contains(tagLower))
        );
      }
      return matchQuery;
    }).toList();

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Tìm kiếm món ăn, đặc sản...',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 15),
          ),
          onChanged: (_) => setState(() {}),
        ),
        actions: [
          if (_searchController.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear, size: 20),
              onPressed: () {
                _searchController.clear();
                setState(() {});
              },
            ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Popular Tags Bar
          SizedBox(
            height: 48,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: _popularTags.length,
              itemBuilder: (context, index) {
                final tag = _popularTags[index];
                final isSelected = _selectedTag == tag;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(tag),
                    selected: isSelected,
                    selectedColor: chipSelectedBg,
                    backgroundColor: chipBg,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? (isDark ? const Color(0xFF7BE0A0) : AppTheme.primaryGreen)
                          : textColor,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      fontSize: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: isSelected ? AppTheme.primaryGreen : chipBorder),
                    ),
                    onSelected: (selected) {
                      if (selected) setState(() => _selectedTag = tag);
                    },
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),

          // Search Results
          Expanded(
            child: results.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off_rounded, size: 64, color: mutedColor),
                        const SizedBox(height: 12),
                        Text('Không tìm thấy món ăn phù hợp', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)),
                        const SizedBox(height: 4),
                        Text('Thử tìm kiếm với từ khóa khác hoặc chụp ảnh để AI nhận dạng.', style: TextStyle(color: mutedColor, fontSize: 13)),
                      ],
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      mainAxisExtent: 220,
                    ),
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      return FoodCard(food: results[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
