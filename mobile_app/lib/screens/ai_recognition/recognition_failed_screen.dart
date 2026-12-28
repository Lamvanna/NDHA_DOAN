import 'dart:io';
import 'package:flutter/material.dart';
import '../../config/api_constants.dart';
import '../../config/app_theme.dart';
import '../../models/recognition_result_model.dart';
import '../food_detail/food_detail_screen.dart';
import 'ai_center_screen.dart';
import '../home/food_list_screen.dart';

class RecognitionFailedScreen extends StatelessWidget {
  final String imagePath;
  final String reason;
  final List<TopPredictionModel> topPredictions;
  final bool isError;

  const RecognitionFailedScreen({
    super.key,
    required this.imagePath,
    required this.reason,
    this.topPredictions = const [],
    this.isError = false,
  });

  Widget _buildPreviewPhoto() {
    final trimmedPath = imagePath.trim();
    if (trimmedPath.isNotEmpty && !trimmedPath.startsWith('http') && !trimmedPath.startsWith('/')) {
      final file = File(trimmedPath);
      if (file.existsSync()) {
        return Image.file(file, fit: BoxFit.cover);
      }
    }

    String rawUrl = trimmedPath;
    if (rawUrl.startsWith('/')) {
      rawUrl = '${ApiConstants.serverOrigin}$rawUrl';
    }
    if (rawUrl.startsWith('http')) {
      return Image.network(
        rawUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, size: 60),
      );
    }
    return const Icon(Icons.broken_image, size: 60);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF14241B) : AppTheme.creamWhite;
    final cardBg = isDark ? const Color(0xFF1E3326) : Colors.white;
    final textColor = isDark ? Colors.white : AppTheme.textDark;
    final mutedColor = isDark ? const Color(0xFFA5B2A8) : AppTheme.textMuted;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(title: const Text('Chưa Thể Nhận Dạng')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Preview of the user's photo
            Container(
              height: 180,
              width: 180,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 10),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: _buildPreviewPhoto(),
            ),
            const SizedBox(height: 20),

            // Notice Box
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isError
                    ? (isDark ? const Color(0xFF3A1F1F) : Colors.red.shade50)
                    : (isDark ? const Color(0xFF33291A) : Colors.amber.shade50),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isError
                      ? (isDark ? Colors.red.shade700 : Colors.red.shade300)
                      : (isDark ? Colors.amber.shade700 : Colors.amber.shade300),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isError ? Icons.error_outline_rounded : Icons.warning_amber_rounded,
                    color: isError
                        ? (isDark ? Colors.red.shade300 : Colors.red.shade700)
                        : (isDark ? Colors.amber.shade300 : Colors.amber.shade800),
                    size: 30,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isError ? 'Không thể phân tích ảnh' : 'Độ tin cậy nhận diện thấp',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isError
                                ? (isDark ? Colors.red.shade200 : Colors.red.shade900)
                                : (isDark ? Colors.amber.shade200 : Colors.amber.shade900),
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          reason,
                          style: TextStyle(
                            fontSize: 12,
                            color: isError
                                ? (isDark ? Colors.red.shade100 : Colors.red.shade900)
                                : (isDark ? Colors.amber.shade100 : Colors.amber.shade900),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (topPredictions.isNotEmpty) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Gợi ý gần nhất từ AI (chạm để xem chi tiết)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textColor),
                ),
              ),
              const SizedBox(height: 10),
              ...topPredictions.map((pred) {
                final rawImg = pred.imageUrl ?? '';
                final imgUrl = rawImg.startsWith('/') ? '${ApiConstants.serverOrigin}$rawImg' : rawImg;
                return GestureDetector(
                  onTap: pred.foodId != null
                      ? () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => FoodDetailScreen(foodId: pred.foodId!)),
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
                        color: isDark ? const Color(0xFF2E4B39) : Colors.grey.shade200,
                      ),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 46,
                            height: 46,
                            child: imgUrl.isNotEmpty
                                ? Image.network(
                                    imgUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      color: AppTheme.primaryLight,
                                      child: const Icon(Icons.restaurant_rounded, color: AppTheme.primaryGreen),
                                    ),
                                  )
                                : Container(
                                    color: AppTheme.primaryLight,
                                    child: const Icon(Icons.restaurant_rounded, color: AppTheme.primaryGreen),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pred.classNameVn,
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: textColor),
                              ),
                              if (pred.provinceName != null && pred.provinceName!.isNotEmpty)
                                Text(pred.provinceName!, style: TextStyle(fontSize: 11.5, color: mutedColor)),
                            ],
                          ),
                        ),
                        Text(
                          pred.percentage,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.accentOrange),
                        ),
                        if (pred.foodId != null)
                          Icon(Icons.chevron_right_rounded, size: 18, color: mutedColor),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 14),
            ],

            // Photography Guide Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: isDark ? const Color(0xFF2E4B39) : Colors.transparent),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hướng dẫn chụp ảnh để AI nhận diện tốt hơn:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: textColor)),
                  const SizedBox(height: 14),
                  _buildGuideItem(Icons.light_mode_outlined, 'Đảm bảo đủ ánh sáng', 'Không chụp trong bóng râm tối hoặc nơi bị ngược sáng mạnh.', textColor, mutedColor),
                  _buildGuideItem(Icons.filter_center_focus_rounded, 'Căn chỉnh món ăn ở giữa', 'Để món ăn chiếm khoảng 70-80% khung hình.', textColor, mutedColor),
                  _buildGuideItem(Icons.soup_kitchen_outlined, 'Thấy rõ đặc trưng món ăn', 'Ví dụ: thấy rõ sợi bún, nước dùng, tôm trên bánh cống, trứng muối bánh pía.', textColor, mutedColor),
                  _buildGuideItem(Icons.no_photography_outlined, 'Tránh ảnh mờ nhòe', 'Giữ chắc tay khi chụp để bức ảnh sắc nét, không bị rung máy.', textColor, mutedColor),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Action Buttons
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const AICenterScreen()),
                  );
                },
                icon: const Icon(Icons.camera_alt_rounded),
                label: const Text('Chụp Lại Ảnh Khác'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const FoodListScreen(initialTitle: '25 Món Ăn Đặc Sản')),
                  );
                },
                child: const Text('Xem Danh Sách 25 Món Ăn ĐBSCL'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuideItem(IconData icon, String title, String desc, Color textColor, Color mutedColor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppTheme.primaryGreen),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: textColor)),
                Text(desc, style: TextStyle(fontSize: 12, color: mutedColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
