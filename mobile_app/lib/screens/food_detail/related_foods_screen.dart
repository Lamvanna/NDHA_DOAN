import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/food_model.dart';
import '../../providers/food_provider.dart';
import '../../widgets/food_catalog_view.dart';

class RelatedFoodsScreen extends StatefulWidget {
  final int foodId;
  final String foodName;

  const RelatedFoodsScreen({
    Key? key,
    required this.foodId,
    required this.foodName,
  }) : super(key: key);

  @override
  State<RelatedFoodsScreen> createState() => _RelatedFoodsScreenState();
}

class _RelatedFoodsScreenState extends State<RelatedFoodsScreen> {
  int _filterMode = 0; // 0: Tất cả gợi ý, 1: Cùng tỉnh, 2: Đặc sản Khmer

  @override
  Widget build(BuildContext context) {
    final foodProvider = context.watch<FoodProvider>();
    final all = foodProvider.allFoods;
    final currentFood = all.where((f) => f.id == widget.foodId).firstOrNull;
    final candidates = all.where((f) => f.id != widget.foodId).toList();

    if (currentFood != null) {
      candidates.sort((a, b) {
        int score(FoodModel item) {
          int s = 0;
          if (currentFood.provinceId != null && item.provinceId == currentFood.provinceId) s += 3;
          if (currentFood.categoryId != null && item.categoryId == currentFood.categoryId) s += 2;
          if (item.isKhmerSpecialty == currentFood.isKhmerSpecialty) s += 1;
          return s;
        }

        return score(b).compareTo(score(a));
      });
    }

    List<FoodModel> related = candidates;
    if (_filterMode == 1 && currentFood?.provinceId != null) {
      related = candidates.where((f) => f.provinceId == currentFood!.provinceId).toList();
    } else if (_filterMode == 2) {
      related = candidates.where((f) => f.isKhmerSpecialty).toList();
    }

    final chips = <CatalogChipItem>[
      CatalogChipItem(
        label: 'Tất cả gợi ý',
        isSelected: _filterMode == 0,
        onTap: () => setState(() => _filterMode = 0),
      ),
      if (currentFood?.provinceName != null)
        CatalogChipItem(
          label: 'Cùng tỉnh ${currentFood!.provinceName}',
          isSelected: _filterMode == 1,
          onTap: () => setState(() => _filterMode = 1),
        ),
      CatalogChipItem(
        label: 'Đặc sản Khmer',
        isSelected: _filterMode == 2,
        onTap: () => setState(() => _filterMode = 2),
      ),
    ];

    return FoodCatalogView(
      title: 'Món Ăn Liên Quan',
      subtitle: 'Gợi ý khám phá cùng "${widget.foodName}"',
      foods: related,
      chips: chips,
      showChipsBar: true,
      onReset: () => setState(() => _filterMode = 0),
    );
  }
}
