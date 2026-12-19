import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../providers/food_provider.dart';

class FilterSortDialog extends StatefulWidget {
  final bool updateProvider;
  final int? initialCategoryId;
  final int? initialProvinceId;
  final bool? initialKhmer;
  final String initialSortBy;

  const FilterSortDialog({
    Key? key,
    this.updateProvider = true,
    this.initialCategoryId,
    this.initialProvinceId,
    this.initialKhmer,
    this.initialSortBy = 'popular',
  }) : super(key: key);

  @override
  State<FilterSortDialog> createState() => _FilterSortDialogState();
}

class _FilterSortDialogState extends State<FilterSortDialog> {
  int? _catId;
  int? _provId;
  bool? _isKhmer;
  String _sortBy = 'popular';

  @override
  void initState() {
    super.initState();
    if (widget.updateProvider) {
      final fp = context.read<FoodProvider>();
      _catId = fp.selectedCategoryId;
      _provId = fp.selectedProvinceId;
      _isKhmer = fp.selectedKhmerFilter;
      _sortBy = fp.selectedSortBy;
    } else {
      _catId = widget.initialCategoryId;
      _provId = widget.initialProvinceId;
      _isKhmer = widget.initialKhmer;
      _sortBy = widget.initialSortBy;
    }
  }

  @override
  Widget build(BuildContext context) {
    final foodProvider = context.watch<FoodProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF1E3326) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF19452D);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Bộ Lọc & Sắp Xếp', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _catId = null;
                      _provId = null;
                      _isKhmer = null;
                      _sortBy = 'popular';
                    });
                  },
                  child: const Text('Đặt lại', style: TextStyle(color: Colors.grey)),
                ),
              ],
            ),
            const Divider(),

            // Sắp xếp
            const SizedBox(height: 8),
            Text('Sắp xếp theo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textColor)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _buildSortChip('Phổ biến nhất', 'popular', isDark),
                _buildSortChip('Mới cập nhật', 'new', isDark),
                _buildSortChip('Tên A - Z', 'name_asc', isDark),
              ],
            ),
            const SizedBox(height: 18),

            // Đặc trưng văn hóa
            Text('Đặc trưng văn hóa ẩm thực', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textColor)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  avatar: const Icon(Icons.temple_buddhist_rounded, size: 16, color: Color(0xFFB45309)),
                  label: const Text('Đặc sản Khmer Nam Bộ'),
                  selected: _isKhmer == true,
                  selectedColor: isDark ? const Color(0xFF3A2D1E) : const Color(0xFFFEF3E2),
                  checkmarkColor: const Color(0xFFB45309),
                  onSelected: (val) => setState(() => _isKhmer = val ? true : null),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Danh mục
            Text('Danh mục ẩm thực', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textColor)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  label: const Text('Tất cả'),
                  selected: _catId == null,
                  onSelected: (val) => setState(() => _catId = null),
                ),
                ...foodProvider.categories.map((c) {
                  return FilterChip(
                    label: Text(c.name),
                    selected: _catId == c.id,
                    onSelected: (val) => setState(() => _catId = val ? c.id : null),
                  );
                }),
              ],
            ),
            const SizedBox(height: 18),

            // Tỉnh thành ĐBSCL (Đủ 13 tỉnh)
            Text('13 Tỉnh thành ĐBSCL', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textColor)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  label: const Text('Tất cả tỉnh'),
                  selected: _provId == null,
                  onSelected: (val) => setState(() => _provId = null),
                ),
                ...foodProvider.provinces.map((p) {
                  return FilterChip(
                    label: Text(p.name),
                    selected: _provId == p.id,
                    onSelected: (val) => setState(() => _provId = val ? p.id : null),
                  );
                }),
              ],
            ),
            const SizedBox(height: 24),

            // Apply Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  if (widget.updateProvider) {
                    foodProvider.applyPresetFilter(
                      categoryId: _catId,
                      provinceId: _provId,
                      isKhmer: _isKhmer,
                      sortBy: _sortBy,
                    );
                  }
                  Navigator.pop(context, {
                    'categoryId': _catId,
                    'provinceId': _provId,
                    'isKhmer': _isKhmer,
                    'sortBy': _sortBy,
                  });
                },
                child: const Text('Áp Dụng Bộ Lọc'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSortChip(String label, String value, bool isDark) {
    final isSelected = _sortBy == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: isDark ? const Color(0xFF263E30) : AppTheme.primaryLight,
      labelStyle: TextStyle(
        color: isSelected
            ? (isDark ? const Color(0xFF6EE7A0) : AppTheme.primaryGreen)
            : (isDark ? Colors.white70 : Colors.black87),
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (val) => setState(() => _sortBy = value),
    );
  }
}
