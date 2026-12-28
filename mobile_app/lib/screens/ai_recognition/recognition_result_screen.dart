import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/api_constants.dart';
import '../../config/app_theme.dart';
import '../../config/design_tokens.dart';
import '../../models/food_model.dart';
import '../../models/recognition_result_model.dart';
import '../../providers/favorite_provider.dart';
import '../food_detail/food_detail_screen.dart';
import 'ai_center_screen.dart';

class RecognitionResultScreen extends StatelessWidget {
  final RecognitionResultModel result;
  final String imagePath;

  const RecognitionResultScreen({
    Key? key,
    required this.result,
    required this.imagePath,
  }) : super(key: key);

  Widget _buildCapturedPhoto(FoodModel? food) {
    final trimmedPath = imagePath.trim();
    if (trimmedPath.isNotEmpty && !trimmedPath.startsWith('http') && !trimmedPath.startsWith('/')) {
      final file = File(trimmedPath);
      if (file.existsSync()) {
        return Image.file(file, fit: BoxFit.cover);
      }
    }

    String rawUrl = trimmedPath.isNotEmpty
        ? trimmedPath
        : (result.inputImageUrl.isNotEmpty ? result.inputImageUrl : (food?.primaryImage ?? ''));
    if (rawUrl.startsWith('/')) {
      rawUrl = '${ApiConstants.serverOrigin}$rawUrl';
    }
    if (rawUrl.startsWith('http')) {
      return Image.network(
        rawUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          color: AppTheme.primaryLight,
          child: const Icon(Icons.fastfood, size: 60, color: AppTheme.primaryGreen),
        ),
      );
    }
    return Container(
      color: AppTheme.primaryLight,
      child: const Icon(Icons.fastfood, size: 60, color: AppTheme.primaryGreen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bestMatch = result.topPredictions.isNotEmpty ? result.topPredictions.first : null;
    final food = result.predictedFood;
    final favProvider = context.watch<FavoriteProvider>();
    final isFav = food != null ? favProvider.isFavorite(food.id) : false;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF14241B) : AppTheme.creamWhite;
    final cardBg = isDark ? const Color(0xFF1E3326) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2E4B39) : Colors.grey.shade200;
    final primaryText = isDark ? Colors.white : AppTheme.primaryDark;
    final bodyText = isDark ? Colors.white70 : AppTheme.textMuted;

    final isLowConfidence = result.status == 'LOW_CONFIDENCE';

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: const Text('Kết Quả Nhận Dạng AI'),
        actions: [
          if (food != null)
            IconButton(
              icon: Icon(isFav ? Icons.favorite : Icons.favorite_border, color: isFav ? Colors.red : null),
              onPressed: () => favProvider.toggleFavorite(food),
            ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg + 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSwitcher(
              duration: AppMotion.normal,
              switchInCurve: AppMotion.curve,
              switchOutCurve: AppMotion.curve,
              child: isLowConfidence
                  ? Container(
                      key: const ValueKey('low-confidence-banner'),
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                      padding: const EdgeInsets.all(AppSpacing.md + 2),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF33291A) : Colors.amber.shade50,
                        borderRadius: AppRadius.mdAll,
                        border: Border.all(
                          color: isDark ? Colors.amber.shade700 : Colors.amber.shade300,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: isDark ? Colors.amber.shade300 : Colors.amber.shade800,
                            size: 22,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Độ tin cậy nhận diện thấp (${result.percentage})',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                    color: isDark ? Colors.amber.shade200 : Colors.amber.shade900,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  result.message.isNotEmpty
                                      ? result.message
                                      : 'Kết quả chỉ mang tính tham khảo. Bạn có thể xem Top 3 gợi ý hoặc chụp lại ảnh rõ hơn.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark ? Colors.amber.shade100 : Colors.amber.shade900,
                                    height: 1.35,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            // Uploaded Food Image & Best Match Card
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: AppRadius.xlAll,
                border: Border.all(color: borderColor),
                boxShadow: AppShadows.soft(isDark),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  // Captured Photo
                  Stack(
                    children: [
                      SizedBox(
                        height: 220,
                        width: double.infinity,
                        child: _buildCapturedPhoto(food),
                      ),
                      // Latency & Model Badge
                      Positioned(
                        bottom: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${result.modelVersion} • ${result.inferenceTimeMs.toStringAsFixed(1)}ms',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Prediction Info
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    bestMatch?.classNameVn ?? 'Món ăn nhận dạng',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: primaryText,
                                    ),
                                  ),
                                  if (bestMatch?.nameKhmer != null && bestMatch!.nameKhmer!.isNotEmpty)
                                    Text(
                                      'Khmer: ${bestMatch.nameKhmer}',
                                      style: TextStyle(
                                        color: isDark ? const Color(0xFFD4A373) : AppTheme.earthBrown,
                                        fontSize: 13,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            // Confidence Tag
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF19452D) : AppTheme.primaryLight,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.primaryGreen),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    'Độ tin cậy',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: isDark ? const Color(0xFF6EE7A0) : AppTheme.primaryGreen,
                                    ),
                                  ),
                                  Text(
                                    result.percentage,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: primaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        if (bestMatch?.shortDescription != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            bestMatch!.shortDescription!,
                            style: TextStyle(fontSize: 13, color: bodyText, height: 1.4),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Top 3 Predictions Bar
            Text(
              'Top 3 Kết Quả Có Khả Năng Phù Hợp',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: isDark ? Colors.white : AppTheme.textDark),
            ),
            const SizedBox(height: 12),

            ...result.topPredictions.map((pred) {
              final isTop1 = pred.rank == 1;
              final rawThumb = pred.imageUrl ?? '';
              final thumbUrl = rawThumb.startsWith('/')
                  ? '${ApiConstants.serverOrigin}$rawThumb'
                  : rawThumb;

              return GestureDetector(
                onTap: pred.foodId != null
                    ? () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FoodDetailScreen(
                              foodId: pred.foodId!,
                              initialFood: isTop1 ? food : null,
                            ),
                          ),
                        );
                      }
                    : null,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isTop1 ? AppTheme.primaryGreen : borderColor,
                      width: isTop1 ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Dish thumbnail with rank badge
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: SizedBox(
                              width: 50,
                              height: 50,
                              child: thumbUrl.isNotEmpty
                                  ? Image.network(
                                      thumbUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        color: AppTheme.primaryLight,
                                        child: const Icon(Icons.restaurant_rounded, color: AppTheme.primaryGreen, size: 22),
                                      ),
                                    )
                                  : Container(
                                      color: AppTheme.primaryLight,
                                      child: const Icon(Icons.restaurant_rounded, color: AppTheme.primaryGreen, size: 22),
                                    ),
                            ),
                          ),
                          Positioned(
                            top: 2,
                            left: 2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: isTop1 ? AppTheme.primaryGreen : Colors.black.withOpacity(0.65),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '#${pred.rank}',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    pred.classNameVn,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: primaryText),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  pred.percentage,
                                  style: TextStyle(
                                    color: isTop1 ? const Color(0xFF43A047) : bodyText,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ],
                            ),
                            if (pred.provinceName != null && pred.provinceName!.isNotEmpty)
                              Text(pred.provinceName!, style: TextStyle(color: bodyText, fontSize: 11)),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: pred.probability.clamp(0.0, 1.0),
                                minHeight: 5,
                                backgroundColor: isDark ? const Color(0xFF2A4535) : Colors.grey.shade200,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  isTop1 ? AppTheme.primaryGreen : AppTheme.accentOrange.withOpacity(0.8),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (pred.foodId != null) ...[
                        const SizedBox(width: 6),
                        Icon(Icons.chevron_right_rounded, color: bodyText, size: 18),
                      ],
                    ],
                  ),
                ),
              );
            }),

            const SizedBox(height: 28),

            // Action Buttons
            if (food != null) ...[
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => FoodDetailScreen(foodId: food.id, initialFood: food)),
                    );
                  },
                  icon: const Icon(Icons.menu_book_rounded, size: 20),
                  label: const Flexible(
                    child: Text(
                      'Xem Chi Tiết Món Ăn & Công Thức',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const AICenterScreen()),
                  );
                },
                icon: const Icon(Icons.refresh_rounded, size: 20),
                label: const Text('Nhận Dạng Lại'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
