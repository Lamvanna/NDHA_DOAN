import 'package:flutter/material.dart';
import '../../config/app_theme.dart';

class TermsPrivacyScreen extends StatelessWidget {
  const TermsPrivacyScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF14241B) : AppTheme.creamWhite;
    final cardBg = isDark ? const Color(0xFF1E3326) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2E4B39) : Colors.grey.shade200;
    final primaryText = isDark ? Colors.white : AppTheme.primaryDark;
    final bodyText = isDark ? const Color(0xFFD6E0D9) : AppTheme.textDark;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(title: const Text('Điều Khoản & Bảo Mật')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.03), blurRadius: 8),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('1. Mục đích sử dụng', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: primaryText)),
              const SizedBox(height: 6),
              Text(
                'Ứng dụng Mekong Food AI được nghiên cứu và phát triển nhằm phục vụ đề tài đồ án tốt nghiệp ngành Công nghệ thông tin. Hệ thống cung cấp công cụ nhận dạng món ăn tự động và tra cứu tri thức văn hóa ẩm thực Đồng bằng sông Cửu Long & Khmer Nam Bộ.',
                style: TextStyle(fontSize: 13, height: 1.5, color: bodyText),
              ),
              const SizedBox(height: 18),

              Text('2. Quyền riêng tư về hình ảnh', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: primaryText)),
              const SizedBox(height: 6),
              Text(
                'Hình ảnh món ăn được người dùng chụp hoặc tải lên từ máy ảnh chỉ được dùng cho mục đích tiền xử lý và trích xuất đặc trưng nhận dạng thông qua mô hình Deep Learning. Hệ thống không lưu trữ bất kỳ hình ảnh nhạy cảm hoặc thông tin cá nhân nào ngoài phạm vi đề tài.',
                style: TextStyle(fontSize: 13, height: 1.5, color: bodyText),
              ),
              const SizedBox(height: 18),

              Text('3. Bảo mật tài khoản', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: primaryText)),
              const SizedBox(height: 6),
              Text(
                'Mật khẩu người dùng được mã hóa một chiều an toàn bằng thuật toán Bcrypt (Salt rounds = 12). Phiên làm việc được bảo vệ bằng chữ ký số JSON Web Token (JWT) theo chuẩn bảo mật quốc tế.',
                style: TextStyle(fontSize: 13, height: 1.5, color: bodyText),
              ),
              const SizedBox(height: 18),

              Text('4. Quyền sở hữu trí tuệ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: primaryText)),
              const SizedBox(height: 6),
              Text(
                'Toàn bộ mã nguồn, trọng số mô hình AI MobileNetV3 và cơ sở dữ liệu ẩm thực thuộc bản quyền nghiên cứu của nhóm tác giả đề tài tốt nghiệp.',
                style: TextStyle(fontSize: 13, height: 1.5, color: bodyText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
