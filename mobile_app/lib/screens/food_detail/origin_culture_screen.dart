import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/food_model.dart';

class OriginCultureScreen extends StatelessWidget {
  final FoodModel food;
  const OriginCultureScreen({Key? key, required this.food}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF14241B) : AppTheme.creamWhite;
    final originText = (food.originHistory != null && food.originHistory!.trim().isNotEmpty)
        ? food.originHistory!
        : 'Món ăn có nguồn gốc lâu đời gắn liền với quá trình khai hoang mở cõi và định cư của cộng đồng các dân tộc anh em tại Đồng bằng sông Cửu Long.';
    final cultureText = (food.culturalSignificance != null && food.culturalSignificance!.trim().isNotEmpty)
        ? food.culturalSignificance!
        : 'Món ăn mang đậm dấu ấn giao lưu văn hóa giữa người Kinh, Khmer và Hoa, biểu trưng cho sự gắn kết gia đình và lòng hiếu khách phương Nam.';

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(title: const Text('Nguồn Gốc & Văn Hóa')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF79543A), Color(0xFF5D3F2A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(color: AppTheme.earthBrown.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4)),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.temple_buddhist_rounded, color: Colors.white, size: 40),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          food.name,
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        if (food.khmerName != null && food.khmerName!.isNotEmpty)
                          Text(
                            'Khmer: ${food.khmerName}',
                            style: const TextStyle(color: Colors.white70, fontSize: 13, fontStyle: FontStyle.italic),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 1. Lịch sử & Nguồn gốc
            _buildCulturalSection(
              icon: Icons.history_edu_rounded,
              title: 'Lịch Sử & Nguồn Gốc Xuất Xứ',
              content: originText,
              color: AppTheme.primaryGreen,
              isDark: isDark,
            ),
            const SizedBox(height: 16),

            // 2. Văn hóa ẩm thực & Giá trị truyền thống
            _buildCulturalSection(
              icon: Icons.diversity_3_rounded,
              title: 'Giá Trị Văn Hóa Truyền Thống',
              content: cultureText,
              color: AppTheme.accentOrange,
              isDark: isDark,
            ),
            const SizedBox(height: 16),

            // 3. Cách thưởng thức
            if (food.servingStyle != null && food.servingStyle!.isNotEmpty) ...[
              _buildCulturalSection(
                icon: Icons.room_service_rounded,
                title: 'Cách Thưởng Thức Truyền Thống',
                content: food.servingStyle!,
                color: const Color(0xFF28613F),
                isDark: isDark,
              ),
              const SizedBox(height: 16),
            ],

            // 4. Khmer Heritage Note
            if (food.isKhmerSpecialty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF253327) : const Color(0xFFFAF1E8),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF39A35).withOpacity(0.35)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.stars_rounded, color: Color(0xFFF39A35), size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Di Sản Ẩm Thực Khmer Nam Bộ',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isDark ? Colors.white : const Color(0xFF543926),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Món ăn đóng vai trò quan trọng trong các dịp lễ tết truyền thống của đồng bào Khmer như Tết Chol Chnam Thmay, Lễ Sen Dolta hay Hội cúng trăng Ok Om Bok.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: isDark ? Colors.white70 : const Color(0xFF79543A),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCulturalSection({
    required IconData icon,
    required String title,
    required String content,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E3326) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? const Color(0xFF2A4535) : Colors.grey.shade200),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: isDark ? Colors.white : AppTheme.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            content,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: isDark ? Colors.white70 : AppTheme.textDark,
            ),
          ),
        ],
      ),
    );
  }
}
