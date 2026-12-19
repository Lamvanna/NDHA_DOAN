import 'package:flutter/material.dart';
import '../../config/api_constants.dart';
import '../../config/app_theme.dart';
import '../../models/food_model.dart';

class IngredientsRecipeScreen extends StatelessWidget {
  final FoodModel food;
  const IngredientsRecipeScreen({Key? key, required this.food}) : super(key: key);

  List<String> _parseCookingSteps(String? rawGuide) {
    final text = (rawGuide ?? '').trim().isNotEmpty
        ? rawGuide!.trim()
        : '1. Sơ chế sạch các nguyên liệu tươi sống.\n'
            '2. Ướp gia vị truyền thống cho ngấm đều.\n'
            '3. Nấu theo quy trình cổ truyền giữ trọn hương vị đặc trưng.\n'
            '4. Trình bày kèm các loại rau đồng ăn kèm và nước chấm gia truyền.';

    final lines = text
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .map((line) => line.replaceFirst(RegExp(r'^(\d+[\.\)\:]|Bước\s*\d+[\.\)\:]?|-|\•)\s*', caseSensitive: false), '').trim())
        .where((line) => line.isNotEmpty)
        .toList();

    return lines.isNotEmpty ? lines : [text];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF14241B) : AppTheme.creamWhite;
    final cardBg = isDark ? const Color(0xFF1E3326) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2E4B39) : Colors.grey.shade200;
    final primaryText = isDark ? Colors.white : AppTheme.primaryDark;
    final bodyText = isDark ? const Color(0xFFD6E0D9) : AppTheme.textDark;
    final mutedText = isDark ? const Color(0xFFA5B2A8) : AppTheme.textMuted;

    final steps = _parseCookingSteps(food.cookingGuide);
    final rawImg = food.primaryImage ?? '';
    final resolvedImg = rawImg.startsWith('/')
        ? '${ApiConstants.serverOrigin}$rawImg'
        : rawImg;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(title: const Text('Nguyên Liệu & Cách Nấu')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Food Summary Header Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: borderColor),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.04), blurRadius: 10),
                ],
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 68,
                      height: 68,
                      color: isDark ? const Color(0xFF14241B) : AppTheme.primaryLight,
                      child: resolvedImg.isNotEmpty
                          ? Image.network(
                              resolvedImg,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(Icons.restaurant, color: AppTheme.primaryGreen, size: 30),
                            )
                          : const Icon(Icons.restaurant, color: AppTheme.primaryGreen, size: 30),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          food.name,
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: primaryText),
                        ),
                        if (food.khmerName != null && food.khmerName!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            food.khmerName!,
                            style: TextStyle(fontSize: 12.5, fontStyle: FontStyle.italic, color: mutedText),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            if (food.provinceName != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF19452D) : AppTheme.primaryLight,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  food.provinceName!,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? const Color(0xFF9DE2B6) : AppTheme.primaryGreen,
                                  ),
                                ),
                              ),
                            if (food.priceRange != null && food.priceRange!.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF33291A) : AppTheme.accentLight,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  food.priceRange!,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? Colors.amber.shade300 : AppTheme.accentOrange,
                                  ),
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
            const SizedBox(height: 22),

            // Ingredients Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Danh Sách Nguyên Liệu', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: primaryText)),
                if (food.ingredients.isNotEmpty)
                  Text(
                    '${food.ingredients.length} thành phần',
                    style: TextStyle(fontSize: 12, color: mutedText, fontWeight: FontWeight.w600),
                  ),
              ],
            ),
            const SizedBox(height: 10),

            if (food.ingredients.isNotEmpty) ...[
              ...food.ingredients.map((ing) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        ing.isKeyIngredient ? Icons.star_rounded : Icons.check_circle_outline_rounded,
                        color: ing.isKeyIngredient ? AppTheme.accentOrange : AppTheme.primaryGreen,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          ing.name,
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: primaryText),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF14241B) : AppTheme.creamWhite,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          ing.quantity ?? 'Vừa đủ',
                          style: TextStyle(color: mutedText, fontSize: 11.5, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  'Bao gồm các sản vật miệt vườn tươi sạch: nước dừa, rau đồng, cá tươi, thảo mộc...',
                  style: TextStyle(fontSize: 13, color: bodyText),
                ),
              ),
            ],
            const SizedBox(height: 24),

            // Cooking Guide Steps
            Text('Các Bước Thực Hiện', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: primaryText)),
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.04), blurRadius: 10),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: List.generate(steps.length, (idx) {
                  final isLast = idx == steps.length - 1;
                  return Padding(
                    padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 13,
                          backgroundColor: isDark ? const Color(0xFF19452D) : AppTheme.primaryLight,
                          child: Text(
                            '${idx + 1}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isDark ? const Color(0xFF9DE2B6) : AppTheme.primaryGreen,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            steps[idx],
                            style: TextStyle(fontSize: 13.5, height: 1.5, color: bodyText),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 20),

            // Serving Style
            if (food.servingStyle != null && food.servingStyle!.isNotEmpty) ...[
              Text('Cách Thưởng Thức Chuẩn Điệu', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: primaryText)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF33291A) : AppTheme.accentLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: isDark ? Colors.amber.shade700.withOpacity(0.5) : Colors.transparent),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.room_service_outlined,
                      color: isDark ? Colors.amber.shade300 : AppTheme.accentOrange,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        food.servingStyle!,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: isDark ? Colors.amber.shade100 : AppTheme.primaryDark,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
