import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/food_provider.dart';
import '../../widgets/food_catalog_view.dart';

class FoodListScreen extends StatelessWidget {
  final String? initialTitle;
  const FoodListScreen({Key? key, this.initialTitle}) : super(key: key);

  String _resolveSubtitle(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('khmer')) {
      return 'Khám phá tinh hoa ẩm thực Khmer Nam Bộ';
    }
    if (lower.contains('bánh')) {
      return 'Hương vị bánh dân gian đậm đà hồn quê miền Tây';
    }
    if (lower.contains('nam bộ') || lower.contains('việt')) {
      return 'Đặc sản trứ danh vùng sông nước Đồng bằng sông Cửu Long';
    }
    if (lower.contains('phổ biến')) {
      return 'Được nhiều thực khách và du khách lựa chọn';
    }
    return 'Khám phá bản đồ ẩm thực Đồng bằng sông Cửu Long';
  }

  @override
  Widget build(BuildContext context) {
    final foodProvider = context.watch<FoodProvider>();
    final title = initialTitle ?? 'Khám Phá Món Ăn';

    final chips = <CatalogChipItem>[
      CatalogChipItem(
        label: 'Tất cả',
        isSelected: foodProvider.selectedCategoryId == null &&
            foodProvider.selectedKhmerFilter == null &&
            foodProvider.selectedProvinceId == null,
        onTap: () => foodProvider.resetFilters(),
      ),
      CatalogChipItem(
        label: 'Đặc sản Khmer',
        isSelected: foodProvider.selectedKhmerFilter == true,
        onTap: () {
          if (foodProvider.selectedKhmerFilter == true) {
            foodProvider.setKhmerFilter(null);
          } else {
            foodProvider.applyPresetFilter(isKhmer: true, sortBy: foodProvider.selectedSortBy);
          }
        },
      ),
      ...foodProvider.categories.map(
        (c) => CatalogChipItem(
          label: c.name,
          isSelected: foodProvider.selectedCategoryId == c.id,
          onTap: () {
            if (foodProvider.selectedCategoryId == c.id) {
              foodProvider.setCategoryFilter(null);
            } else {
              foodProvider.applyPresetFilter(categoryId: c.id, sortBy: foodProvider.selectedSortBy);
            }
          },
        ),
      ),
    ];

    return FoodCatalogView(
      title: title,
      subtitle: _resolveSubtitle(title),
      foods: foodProvider.foods,
      chips: chips,
      isLoading: foodProvider.isLoading,
      selectedSort: foodProvider.selectedSortBy,
      onSortChanged: (sort) => foodProvider.setSortBy(sort),
      onRefresh: () => foodProvider.loadInitialData(),
      onReset: () => foodProvider.resetFilters(),
    );
  }
}
