import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../config/api_constants.dart';
import '../../providers/food_provider.dart';
import '../../providers/recognition_provider.dart';
import '../food_detail/food_detail_screen.dart';
import '../home/food_list_screen.dart';
import '../profile/recognition_history_screen.dart';
import 'camera_screen.dart';
import 'image_preview_screen.dart';

class AICenterScreen extends StatefulWidget {
  const AICenterScreen({Key? key}) : super(key: key);

  @override
  State<AICenterScreen> createState() => _AICenterScreenState();
}

class _AICenterScreenState extends State<AICenterScreen> {
  Future<void> _pickFromGallery(BuildContext context) async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 88);

    if (pickedFile != null && context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ImagePreviewScreen(
            initialImagePath: pickedFile.path,
            fromCamera: false,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foodProvider = context.watch<FoodProvider>();
    final recogProvider = context.watch<RecognitionProvider>();

    final bgColor = isDark ? const Color(0xFF14241B) : const Color(0xFFFFFCF5);
    final cardBg = isDark ? const Color(0xFF1E3326) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2E4B39) : const Color(0xFFE7ECE4);
    final textColor = isDark ? Colors.white : const Color(0xFF19452D);
    final mutedColor = isDark ? const Color(0xFFA5B2A8) : const Color(0xFF555D56);

    final supportedFoods = foodProvider.allFoods;
    final recentHistory = recogProvider.history.take(3).toList();
    final canPop = Navigator.canPop(context);

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        children: [
          // Soft decorative green wash at top-right (matching app theme)
          Positioned(
            top: -20,
            right: -20,
            child: IgnorePointer(
              child: Container(
                width: 260,
                height: 150,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.7, -0.6),
                    radius: 1.1,
                    colors: [
                      const Color(0xFFCDE2D1).withOpacity(isDark ? 0.14 : 0.45),
                      const Color(0xFFE2EFE4).withOpacity(isDark ? 0.04 : 0.2),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // ==========================================
                // 1. CUSTOM HEADER BAR
                // ==========================================
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: Row(
                    children: [
                      if (canPop) ...[
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: cardBg,
                              shape: BoxShape.circle,
                              border: Border.all(color: borderColor),
                            ),
                            child: Icon(Icons.arrow_back_rounded, color: textColor, size: 20),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ] else ...[
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1F3B2B) : const Color(0xFFEAF4E8),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.auto_awesome_rounded,
                            color: Color(0xFF28613F),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Trung Tâm Nhận Dạng AI',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: textColor,
                                letterSpacing: -0.2,
                              ),
                            ),
                            Text(
                              'MobileNetV3 • Thị giác máy tính',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: mutedColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const RecognitionHistoryScreen()),
                          );
                        },
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: cardBg,
                            shape: BoxShape.circle,
                            border: Border.all(color: borderColor),
                          ),
                          child: Icon(
                            Icons.history_rounded,
                            color: isDark ? const Color(0xFF6EE7A0) : const Color(0xFF28613F),
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ==========================================
                // 2. SCROLLABLE CONTENT
                // ==========================================
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // HERO AI SHOWCASE CARD
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF19452D), Color(0xFF28613F), Color(0xFF347A4E)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF19452D).withOpacity(0.28),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Stack(
                            children: [
                              Positioned(
                                right: -26,
                                top: -26,
                                child: Container(
                                  width: 110,
                                  height: 110,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.06),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              Column(
                                children: [
                                  // Layered Scanner Emblem
                                  Container(
                                    width: 78,
                                    height: 78,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.12),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.25),
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Center(
                                      child: Container(
                                        width: 56,
                                        height: 56,
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.18),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.center_focus_strong_rounded,
                                          size: 32,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFD54F).withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: const Color(0xFFFFD54F).withOpacity(0.45),
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.auto_awesome_rounded, color: Color(0xFFFFD54F), size: 13),
                                        SizedBox(width: 4),
                                        Text(
                                          'AI Thị Giác Máy Tính',
                                          style: TextStyle(
                                            color: Color(0xFFFFE082),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Nhận Dạng Món Ăn Miền Tây',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 17.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Phân tích hình ảnh món ăn vùng ĐBSCL & Khmer Nam Bộ, hiển thị tên món, nguyên liệu và câu chuyện văn hóa.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.86),
                                      fontSize: 12,
                                      height: 1.4,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  // 3-Stat Glass Bar
                                  Container(
                                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: Colors.white.withOpacity(0.16)),
                                    ),
                                    child: IntrinsicHeight(
                                      child: Row(
                                        children: [
                                          _buildHeroStat('25', 'Món đặc sản'),
                                          VerticalDivider(
                                            width: 1,
                                            thickness: 1,
                                            color: Colors.white.withOpacity(0.22),
                                          ),
                                          _buildHeroStat('Top 3', 'Gợi ý độ khớp'),
                                          VerticalDivider(
                                            width: 1,
                                            thickness: 1,
                                            color: Colors.white.withOpacity(0.22),
                                          ),
                                          _buildHeroStat('13', 'Tỉnh ĐBSCL'),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // 2 PRIMARY ACTION CARDS
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Camera Action
                              Expanded(
                                child: GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => const CameraScreen()),
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [Color(0xFF245A3B), Color(0xFF347C4F)],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF28613F).withOpacity(0.28),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 50,
                                          height: 50,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.18),
                                            shape: BoxShape.circle,
                                            border: Border.all(color: Colors.white.withOpacity(0.28)),
                                          ),
                                          child: const Icon(
                                            Icons.camera_alt_rounded,
                                            size: 26,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(height: 11),
                                        const Text(
                                          'Chụp Ảnh',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15.5,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          'Mở máy ảnh trực tiếp',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Colors.white.withOpacity(0.84),
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),

                              // Gallery Action
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => _pickFromGallery(context),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
                                    decoration: BoxDecoration(
                                      color: isDark ? const Color(0xFF242B22) : const Color(0xFFFFFBF4),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: const Color(0xFFF39A35).withOpacity(isDark ? 0.35 : 0.45),
                                        width: 1.2,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 50,
                                          height: 50,
                                          decoration: BoxDecoration(
                                            color: isDark
                                                ? const Color(0xFFF39A35).withOpacity(0.18)
                                                : const Color(0xFFFFF0DB),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.photo_library_rounded,
                                            size: 26,
                                            color: Color(0xFFE6841C),
                                          ),
                                        ),
                                        const SizedBox(height: 11),
                                        Text(
                                          'Bộ Sưu Tập',
                                          style: TextStyle(
                                            color: textColor,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15.5,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          'Chọn từ ảnh có sẵn',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(color: mutedColor, fontSize: 11),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // SUPPORTED DISHES STRIP
                        if (supportedFoods.isNotEmpty) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.restaurant_menu_rounded, color: Color(0xFF28613F), size: 19),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Hỗ trợ nhận dạng (${supportedFoods.length} món)',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: textColor,
                                    ),
                                  ),
                                ],
                              ),
                              GestureDetector(
                                onTap: () {
                                  foodProvider.resetFilters();
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const FoodListScreen(initialTitle: '25 Món AI Nhận Dạng'),
                                    ),
                                  );
                                },
                                child: const Text(
                                  'Xem tất cả >',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF28613F),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 36,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: supportedFoods.length > 8 ? 8 : supportedFoods.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 8),
                              itemBuilder: (context, index) {
                                final food = supportedFoods[index];
                                return GestureDetector(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => FoodDetailScreen(foodId: food.id, initialFood: food),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: cardBg,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: borderColor),
                                    ),
                                    child: Text(
                                      food.name,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: textColor,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // RECENT RECOGNITION HISTORY (if any)
                        if (recentHistory.isNotEmpty) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.history_rounded, color: Color(0xFF28613F), size: 19),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Nhận dạng gần đây',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: textColor,
                                    ),
                                  ),
                                ],
                              ),
                              GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const RecognitionHistoryScreen()),
                                  );
                                },
                                child: const Text(
                                  'Lịch sử >',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF28613F),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ...recentHistory.map((item) {
                            final foodId = item['food_id'] as int?;
                            final name = item['class_name_vn'] ?? item['predicted_label'] ?? 'Món ăn';
                            final percentage = item['percentage'] ?? '';
                            String imgUrl = item['input_image_url'] ?? '';
                            if (imgUrl.startsWith('/')) {
                              imgUrl = '${ApiConstants.serverOrigin}$imgUrl';
                            }
                            return GestureDetector(
                              onTap: foodId != null
                                  ? () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => FoodDetailScreen(foodId: foodId)),
                                      );
                                    }
                                  : null,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: cardBg,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: borderColor),
                                ),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: Container(
                                        width: 44,
                                        height: 44,
                                        color: isDark ? const Color(0xFF14241B) : const Color(0xFFEAF4E8),
                                        child: imgUrl.isNotEmpty
                                            ? Image.network(
                                                imgUrl,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, __, ___) => const Icon(
                                                  Icons.fastfood_rounded,
                                                  color: Color(0xFF28613F),
                                                  size: 20,
                                                ),
                                              )
                                            : const Icon(
                                                Icons.fastfood_rounded,
                                                color: Color(0xFF28613F),
                                                size: 20,
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        name.toString(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                          color: textColor,
                                        ),
                                      ),
                                    ),
                                    if (percentage.toString().isNotEmpty)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: isDark ? const Color(0xFF263E30) : const Color(0xFFEAF4E8),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          percentage.toString(),
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: isDark ? const Color(0xFF6EE7A0) : const Color(0xFF28613F),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: 12),
                        ],

                        // PHOTOGRAPHY TIPS CARD
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: borderColor),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(isDark ? 0.16 : 0.03),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFFF39A35).withOpacity(0.18)
                                          : const Color(0xFFFFF3E0),
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: const Icon(
                                      Icons.lightbulb_outline_rounded,
                                      color: Color(0xFFE6841C),
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Mẹo chụp ảnh nhận dạng chính xác cao',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                        color: textColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              _buildTipRow(
                                number: '1',
                                icon: Icons.wb_sunny_outlined,
                                title: 'Ánh sáng rõ ràng',
                                desc: 'Chụp nơi đủ sáng, tránh bị ngược sáng hoặc bóng tay che món ăn.',
                                isDark: isDark,
                                textColor: textColor,
                                mutedColor: mutedColor,
                              ),
                              _buildTipRow(
                                number: '2',
                                icon: Icons.crop_free_rounded,
                                title: 'Lấy trọn món ăn',
                                desc: 'Đặt tô/đĩa món ăn vào chính giữa khung hình, không để quá xa.',
                                isDark: isDark,
                                textColor: textColor,
                                mutedColor: mutedColor,
                              ),
                              _buildTipRow(
                                number: '3',
                                icon: Icons.stay_current_portrait_rounded,
                                title: 'Góc chụp 45° hoặc từ trên xuống',
                                desc: 'Giúp AI thấy rõ nước lèo, sợi bún, bánh và màu sắc nguyên liệu.',
                                isDark: isDark,
                                textColor: textColor,
                                mutedColor: mutedColor,
                                isLast: true,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroStat(String value, String label) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.82),
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTipRow({
    required String number,
    required IconData icon,
    required String title,
    required String desc,
    required bool isDark,
    required Color textColor,
    required Color mutedColor,
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF263E30) : const Color(0xFFEAF4E8),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                number,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: isDark ? const Color(0xFF6EE7A0) : const Color(0xFF28613F),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 14, color: const Color(0xFF28613F)),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  desc,
                  style: TextStyle(fontSize: 11.5, color: mutedColor, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
