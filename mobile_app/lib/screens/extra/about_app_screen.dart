import 'package:flutter/material.dart';
import '../../config/app_theme.dart';

class AboutAppScreen extends StatelessWidget {
  const AboutAppScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF14241B) : AppTheme.creamWhite;
    final cardBg = isDark ? const Color(0xFF1E3326) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2E4B39) : Colors.grey.shade200;
    final primaryText = isDark ? Colors.white : AppTheme.primaryDark;
    final bodyText = isDark ? const Color(0xFFD6E0D9) : AppTheme.textDark;
    final mutedText = isDark ? const Color(0xFFA5B2A8) : AppTheme.textMuted;
    final labelColor = isDark ? const Color(0xFF9DE2B6) : AppTheme.earthBrown;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(title: const Text('Giới Thiệu Ứng Dụng')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // App Logo
            Image.asset(
              'assets/images/Logo.png',
              width: 96,
              height: 96,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 16),
            Text(
              'MEKONG FOOD AI',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryText),
            ),
            Text('Phiên bản 1.0.0 (Đồ Án Tốt Nghiệp CNTT)', style: TextStyle(color: mutedText, fontSize: 12)),
            const SizedBox(height: 24),

            // Project Information Box
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: borderColor),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.04), blurRadius: 10),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Thông Tin Đề Tài Tốt Nghiệp', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: primaryText)),
                  Divider(height: 18, color: borderColor),
                  _buildInfoRow('Tên đề tài:', 'Xây dựng ứng dụng nhận dạng và giới thiệu món ăn địa phương từ hình ảnh sử dụng thị giác máy tính.', labelColor: labelColor, valueColor: bodyText),
                  _buildInfoRow('Phạm vi:', '25 món ăn đặc sản Đồng bằng sông Cửu Long & Ẩm thực Khmer Nam Bộ (13 tỉnh thành).', labelColor: labelColor, valueColor: bodyText),
                  _buildInfoRow('Mô hình AI:', 'MobileNetV3-Small (Transfer Learning PyTorch, Top-1: 98.0%, Top-3: 100.0% trên tập món thực tế).', labelColor: labelColor, valueColor: bodyText),
                  _buildInfoRow('Công nghệ Backend:', 'Python, FastAPI, SQLAlchemy, PostgreSQL.', labelColor: labelColor, valueColor: bodyText),
                  _buildInfoRow('Mobile App:', 'Flutter, Dart, Material Design 3, Provider, Dio.', labelColor: labelColor, valueColor: bodyText),
                  _buildInfoRow('Admin Web:', 'HTML5, CSS3, JavaScript, Chart.js.', labelColor: labelColor, valueColor: bodyText),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Cultural Mission Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF19452D) : AppTheme.primaryLight,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: isDark ? const Color(0xFF2E4B39) : Colors.transparent),
              ),
              child: Row(
                children: [
                  Icon(Icons.volunteer_activism_rounded, color: isDark ? const Color(0xFF9DE2B6) : AppTheme.primaryGreen, size: 32),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Sứ mệnh: Bảo tồn, quảng bá và lan tỏa tinh hoa ẩm thực truyền thống ĐBSCL cùng di sản văn hóa dân tộc Khmer Nam Bộ đến bạn bè trong nước và quốc tế.',
                      style: TextStyle(fontSize: 12.5, color: isDark ? Colors.white : AppTheme.primaryDark, height: 1.4),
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

  Widget _buildInfoRow(String label, String value, {required Color labelColor, required Color valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: labelColor)),
          ),
          Expanded(
            child: Text(value, style: TextStyle(fontSize: 12.5, color: valueColor, height: 1.35)),
          ),
        ],
      ),
    );
  }
}
