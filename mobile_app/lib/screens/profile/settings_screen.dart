import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../providers/theme_provider.dart';
import '../../providers/auth_provider.dart';
import '../extra/terms_privacy_screen.dart';
import '../extra/about_app_screen.dart';
import '../extra/help_guide_screen.dart';
import '../extra/feedback_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final authProvider = context.watch<AuthProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E3326) : Colors.white;
    final sectionHeaderColor = isDark ? const Color(0xFF5DB07E) : AppTheme.primaryDark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF14241B) : AppTheme.creamWhite,
      appBar: AppBar(title: const Text('Cài Đặt Hệ Thống')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Section 1: Giao diện & Ngôn ngữ
          Text('Giao Diện & Ngôn Ngữ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: sectionHeaderColor)),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? const Color(0xFF2A4535) : const Color(0xFFF1F5F9)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 6)],
            ),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined, color: AppTheme.primaryGreen),
                  title: const Text('Chế độ tối (Dark Mode)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  value: themeProvider.isDarkMode,
                  activeThumbColor: AppTheme.primaryGreen,
                  onChanged: (val) => themeProvider.toggleTheme(val),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.language_rounded, color: AppTheme.accentOrange),
                  title: const Text('Ngôn ngữ hiển thị', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    themeProvider.currentLanguage == 'km'
                        ? 'ភាសាខ្មែរ (Tiếng Khmer)'
                        : themeProvider.currentLanguage == 'en'
                            ? 'English'
                            : 'Tiếng Việt (Mặc định)',
                    style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showLanguageDialog(context, themeProvider),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Section 2: Quyền ứng dụng & Thiết bị
          Text('Quyền Ứng Dụng & Thiết Bị', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: sectionHeaderColor)),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? const Color(0xFF2A4535) : const Color(0xFFF1F5F9)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 6)],
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined, color: AppTheme.primaryGreen),
                  title: const Text('Quyền Máy Ảnh (Camera)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: const Text('Dùng để chụp ảnh nhận dạng món ăn trực tiếp', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                  trailing: const Icon(Icons.check_circle, color: AppTheme.primaryGreen, size: 18),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined, color: Colors.blue),
                  title: const Text('Quyền Thư Viện Ảnh (Gallery)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: const Text('Dùng để chọn ảnh món ăn có sẵn từ thiết bị', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                  trailing: const Icon(Icons.check_circle, color: AppTheme.primaryGreen, size: 18),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cleaning_services_outlined, color: Colors.amber),
                  title: const Text('Xóa bộ nhớ đệm hình ảnh', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  subtitle: const Text('Giải phóng dung lượng lưu trữ cục bộ', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Đã dọn dẹp sạch bộ nhớ đệm!')),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Section 3: Trợ giúp & Điều khoản
          Text('Hỗ Trợ & Chính Sách', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: sectionHeaderColor)),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? const Color(0xFF2A4535) : const Color(0xFFF1F5F9)),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 6)],
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.help_outline_rounded, color: Colors.blue),
                  title: const Text('Hướng dẫn sử dụng', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpGuideScreen())),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.rate_review_outlined, color: Colors.teal),
                  title: const Text('Gửi phản hồi & Đóng góp ý kiến', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FeedbackScreen())),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.security_outlined, color: AppTheme.earthBrown),
                  title: const Text('Điều khoản & Chính sách quyền riêng tư', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TermsPrivacyScreen())),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded, color: AppTheme.primaryGreen),
                  title: const Text('Giới thiệu đồ án Mekong Food AI', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutAppScreen())),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Section 4: Thông tin phiên bản
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? const Color(0xFF2A4535) : const Color(0xFFF1F5F9)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Phiên bản ứng dụng', style: TextStyle(fontSize: 13, color: AppTheme.textMuted)),
                    Text('v1.0.0 (Thesis Edition)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: sectionHeaderColor)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Mô hình Deep Learning', style: TextStyle(fontSize: 13, color: AppTheme.textMuted)),
                    Text('MobileNetV3-Small (PyTorch)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.primaryGreen)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // Logout Button
          if (authProvider.isAuthenticated)
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Đăng xuất'),
                      content: const Text('Bạn có chắc chắn muốn đăng xuất?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                          onPressed: () {
                            Navigator.pop(ctx);
                            authProvider.logout();
                            Navigator.pop(context);
                          },
                          child: const Text('Đăng Xuất', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Đăng Xuất Tài Khoản'),
              ),
            ),
        ],
      ),
    );
  }

  void _showLanguageDialog(BuildContext context, ThemeProvider themeProvider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Chọn Ngôn Ngữ'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Tiếng Việt (Mặc định)'),
              leading: Icon(
                themeProvider.currentLanguage == 'vi' ? Icons.radio_button_checked : Icons.radio_button_off,
                color: AppTheme.primaryGreen,
              ),
              onTap: () {
                themeProvider.setLanguage('vi');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: const Text('ភាសាខ្មែរ (Tiếng Khmer Nam Bộ)'),
              leading: Icon(
                themeProvider.currentLanguage == 'km' ? Icons.radio_button_checked : Icons.radio_button_off,
                color: AppTheme.primaryGreen,
              ),
              onTap: () {
                themeProvider.setLanguage('km');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: const Text('English (Tiếng Anh)'),
              leading: Icon(
                themeProvider.currentLanguage == 'en' ? Icons.radio_button_checked : Icons.radio_button_off,
                color: AppTheme.primaryGreen,
              ),
              onTap: () {
                themeProvider.setLanguage('en');
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }
}
