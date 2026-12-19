import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../providers/food_provider.dart';
import 'food_list_screen.dart';

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final foodProvider = context.watch<FoodProvider>();
    final categories = foodProvider.categories;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0E1812) : AppTheme.creamWhite;
    final cardBg = isDark ? const Color(0xFF17261D) : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(title: const Text('Danh Mục Ẩm Thực')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          final textColor = isDark ? Colors.white : AppTheme.textDark;
          final mutedColor = isDark ? Colors.white70 : AppTheme.textMuted;
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: isDark ? Border.all(color: Colors.white12) : null,
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
                    ],
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              leading: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.primaryGreen.withOpacity(0.22) : AppTheme.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.restaurant_menu_rounded, color: AppTheme.primaryGreen, size: 26),
              ),
              title: Text(cat.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: textColor)),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  cat.description ?? '${cat.foodsCount} món ăn đặc sản',
                  style: TextStyle(color: mutedColor, fontSize: 12),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.accentOrange.withOpacity(0.2) : AppTheme.accentLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${cat.foodsCount} món',
                  style: const TextStyle(color: AppTheme.accentOrange, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
              onTap: () {
                if (cat.id == 3 || cat.slug == 'dac-san-khmer') {
                  foodProvider.applyPresetFilter(isKhmer: true);
                } else {
                  foodProvider.applyPresetFilter(categoryId: cat.id);
                }
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => FoodListScreen(initialTitle: cat.name)),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
