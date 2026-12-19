import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../providers/food_provider.dart';
import '../../widgets/food_catalog_view.dart';

class ProvinceFoodsScreen extends StatefulWidget {
  const ProvinceFoodsScreen({Key? key}) : super(key: key);

  @override
  State<ProvinceFoodsScreen> createState() => _ProvinceFoodsScreenState();
}

class _ProvinceFoodsScreenState extends State<ProvinceFoodsScreen> {
  int _selectedProvinceIndex = 0;

  @override
  Widget build(BuildContext context) {
    final foodProvider = context.watch<FoodProvider>();
    final provinces = foodProvider.provinces;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (provinces.isEmpty) {
      return Scaffold(
        backgroundColor: isDark ? const Color(0xFF14241B) : AppTheme.creamWhite,
        appBar: AppBar(title: const Text('13 Tỉnh Thành ĐBSCL')),
        body: const Center(child: CircularProgressIndicator(color: AppTheme.primaryGreen)),
      );
    }

    final safeIndex = _selectedProvinceIndex.clamp(0, provinces.length - 1);
    final currentProvince = provinces[safeIndex];
    final provinceFoods = foodProvider.allFoods
        .where((f) => f.provinceId == currentProvince.id || f.provinceName == currentProvince.name)
        .toList();

    final chips = List<CatalogChipItem>.generate(provinces.length, (index) {
      final p = provinces[index];
      return CatalogChipItem(
        label: p.name,
        isSelected: safeIndex == index,
        onTap: () => setState(() => _selectedProvinceIndex = index),
      );
    });

    final Widget? overviewBanner = (currentProvince.specialtyOverview != null &&
            currentProvince.specialtyOverview!.trim().isNotEmpty)
        ? Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF253327) : const Color(0xFFFAF1E8),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFF39A35).withOpacity(0.35)),
            ),
            child: Row(
              children: [
                const Icon(Icons.location_city_rounded, color: Color(0xFFF39A35), size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    currentProvince.specialtyOverview!,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.white70 : const Color(0xFF543926),
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          )
        : null;

    return FoodCatalogView(
      title: '13 Tỉnh Thành ĐBSCL',
      subtitle: 'Đặc sản trứ danh tại ${currentProvince.name}',
      foods: provinceFoods,
      chips: chips,
      showChipsBar: true,
      topBanner: overviewBanner,
      isLoading: foodProvider.isLoading,
      onRefresh: () => foodProvider.loadInitialData(),
    );
  }
}
