import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/food_provider.dart';
import '../../widgets/food_catalog_view.dart';

class FeaturedFoodsScreen extends StatefulWidget {
  const FeaturedFoodsScreen({Key? key}) : super(key: key);

  @override
  State<FeaturedFoodsScreen> createState() => _FeaturedFoodsScreenState();
}

class _FeaturedFoodsScreenState extends State<FeaturedFoodsScreen> {
  int? _selectedCategoryId;
  bool _khmerOnly = false;

  @override
  Widget build(BuildContext context) {
    final foodProvider = context.watch<FoodProvider>();
    final baseList = foodProvider.featuredFoods.isNotEmpty
        ? foodProvider.featuredFoods
        : foodProvider.allFoods;

    final filtered = baseList.where((f) {
      if (_khmerOnly && !f.isKhmerSpecialty) return false;
      if (_selectedCategoryId != null && f.categoryId != _selectedCategoryId) return false;
      return true;
    }).toList();

    final chips = <CatalogChipItem>[
      CatalogChipItem(
        label: 'Tất cả',
        isSelected: !_khmerOnly && _selectedCategoryId == null,
        onTap: () => setState(() {
          _khmerOnly = false;
          _selectedCategoryId = null;
        }),
      ),
      CatalogChipItem(
        label: 'Đặc sản Khmer',
        isSelected: _khmerOnly,
        onTap: () => setState(() => _khmerOnly = !_khmerOnly),
      ),
      ...foodProvider.categories.map(
        (c) => CatalogChipItem(
          label: c.name,
          isSelected: _selectedCategoryId == c.id,
          onTap: () => setState(() {
            _selectedCategoryId = (_selectedCategoryId == c.id) ? null : c.id;
          }),
        ),
      ),
    ];

    return FoodCatalogView(
      title: 'Món Ăn Nổi Bật',
      subtitle: 'Tinh hoa ẩm thực miền Tây được yêu thích nhất',
      foods: filtered,
      chips: chips,
      isLoading: foodProvider.isLoading,
      onRefresh: () => foodProvider.loadInitialData(),
      onReset: () => setState(() {
        _khmerOnly = false;
        _selectedCategoryId = null;
      }),
    );
  }
}
