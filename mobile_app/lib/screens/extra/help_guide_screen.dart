import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../ai_recognition/ai_center_screen.dart';
import 'feedback_screen.dart';

class HelpGuideScreen extends StatelessWidget {
  const HelpGuideScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF14241B) : AppTheme.creamWhite;
    final cardBg = isDark ? const Color(0xFF1E3326) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2E4B39) : Colors.grey.shade200;
    final primaryText = isDark ? Colors.white : AppTheme.primaryDark;
    final bodyText = isDark ? const Color(0xFFD6E0D9) : AppTheme.textDark;
    final mutedText = isDark ? const Color(0xFFA5B2A8) : AppTheme.textMuted;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(title: const Text('Trợ Giúp & Hướng Dẫn')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Hướng Dẫn Thao Tác Nhanh', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryText)),
          const SizedBox(height: 12),

          _buildStepCard(
            step: '1',
            title: 'Chụp hoặc tải ảnh món ăn',
            desc: 'Chạm vào nút Camera màu xanh ở chính giữa thanh điều hướng để mở trung tâm nhận dạng AI.',
            isDark: isDark,
            cardBg: cardBg,
            borderColor: borderColor,
            primaryText: primaryText,
            mutedText: mutedText,
          ),
          _buildStepCard(
            step: '2',
            title: 'Xem kết quả dự đoán từ AI',
            desc: 'Mô hình MobileNetV3-Small sẽ phân tích hình ảnh và trả về Top 3 món ăn có khả năng trùng khớp nhất.',
            isDark: isDark,
            cardBg: cardBg,
            borderColor: borderColor,
            primaryText: primaryText,
            mutedText: mutedText,
          ),
          _buildStepCard(
            step: '3',
            title: 'Tìm hiểu văn hóa & công thức',
            desc: 'Nhấn vào món ăn để khám phá nguồn gốc lịch sử, ý nghĩa văn hóa Khmer / Nam Bộ và công thức chế biến.',
            isDark: isDark,
            cardBg: cardBg,
            borderColor: borderColor,
            primaryText: primaryText,
            mutedText: mutedText,
          ),
          _buildStepCard(
            step: '4',
            title: 'Lưu món ăn yêu thích',
            desc: 'Nhấn vào biểu tượng trái tim để lưu lại những món ăn bạn muốn thưởng thức hoặc nấu thử.',
            isDark: isDark,
            cardBg: cardBg,
            borderColor: borderColor,
            primaryText: primaryText,
            mutedText: mutedText,
          ),

          const SizedBox(height: 20),
          Text('Câu Hỏi Thường Gặp (FAQ)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryText)),
          const SizedBox(height: 12),

          _buildFaqItem(
            'Tại sao AI không nhận dạng được món ăn của tôi?',
            'Điều này có thể do ảnh chụp bị mờ, thiếu sáng, hoặc món ăn nằm ngoài danh mục 25 đặc sản ĐBSCL được huấn luyện trong phạm vi đề tài.',
            isDark: isDark,
            cardBg: cardBg,
            borderColor: borderColor,
            primaryText: primaryText,
            bodyText: bodyText,
          ),
          _buildFaqItem(
            'Ứng dụng có thể chạy khi mất mạng không?',
            'Khi mất mạng, bạn vẫn có thể xem danh sách món ăn và thông tin đã lưu cache trong máy. Chức năng nhận dạng AI trực tuyến cần kết nối tới máy chủ.',
            isDark: isDark,
            cardBg: cardBg,
            borderColor: borderColor,
            primaryText: primaryText,
            bodyText: bodyText,
          ),

          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const AICenterScreen()));
                  },
                  icon: const Icon(Icons.camera_alt_outlined, size: 18),
                  label: const Text('Thử Nhận Dạng'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const FeedbackScreen()));
                  },
                  icon: const Icon(Icons.feedback_outlined, size: 18),
                  label: const Text('Gửi Góp Ý'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStepCard({
    required String step,
    required String title,
    required String desc,
    required bool isDark,
    required Color cardBg,
    required Color borderColor,
    required Color primaryText,
    required Color mutedText,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.16 : 0.02), blurRadius: 6),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: isDark ? const Color(0xFF19452D) : AppTheme.primaryLight,
            child: Text(
              step,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: isDark ? const Color(0xFF9DE2B6) : AppTheme.primaryGreen,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: primaryText)),
                const SizedBox(height: 3),
                Text(desc, style: TextStyle(fontSize: 12.5, color: mutedText, height: 1.35)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFaqItem(
    String q,
    String a, {
    required bool isDark,
    required Color cardBg,
    required Color borderColor,
    required Color primaryText,
    required Color bodyText,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: ExpansionTile(
        iconColor: primaryText,
        collapsedIconColor: primaryText,
        title: Text(q, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: primaryText)),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Text(a, style: TextStyle(fontSize: 12.5, color: bodyText, height: 1.45)),
          ),
        ],
      ),
    );
  }
}
