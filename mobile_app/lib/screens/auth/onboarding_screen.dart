import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import 'login_screen.dart';
import '../main_navigation_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({Key? key}) : super(key: key);

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, dynamic>> _slides = [
    {
      'icon': Icons.camera_enhance_rounded,
      'title': 'Nhận Dạng Món Ăn Bằng AI',
      'desc': 'Chỉ cần chụp ảnh hoặc chọn ảnh từ thiết bị, mô hình Deep Learning MobileNetV3 sẽ tự động nhận diện món ăn trong chớp mắt.',
      'color': AppTheme.primaryGreen,
    },
    {
      'icon': Icons.temple_buddhist_rounded,
      'title': 'Ẩm Thực Khmer & Miền Tây',
      'desc': 'Khám phá 25 món ăn đặc sắc từ 13 tỉnh thành ĐBSCL, tôn vinh nét đẹp văn hóa ẩm thực truyền thống Kinh - Khmer Nam Bộ.',
      'color': AppTheme.earthBrown,
    },
    {
      'icon': Icons.menu_book_rounded,
      'title': 'Nguồn Gốc & Công Thức Chuẩn Vị',
      'desc': 'Tìm hiểu lịch sử ra đời, giá trị văn hóa dân gian cùng hướng dẫn cách chế biến chi tiết cho từng món ăn.',
      'color': AppTheme.accentOrange,
    },
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF14241B) : AppTheme.creamWhite;
    final titleColor = isDark ? Colors.white : AppTheme.primaryDark;
    final mutedColor = isDark ? const Color(0xFFA5B2A8) : AppTheme.textMuted;
    final skipColor = isDark ? const Color(0xFF6EE7A0) : AppTheme.primaryGreen;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
              );
            },
            child: Text('Bỏ qua', style: TextStyle(color: skipColor, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            color: (slide['color'] as Color).withValues(alpha: isDark ? 0.22 : 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(slide['icon'] as IconData, size: 70, color: slide['color'] as Color),
                        ),
                        const SizedBox(height: 36),
                        Text(
                          slide['title'] as String,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: titleColor,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          slide['desc'] as String,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            color: mutedColor,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            // Indicators & Buttons
            Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _slides.length,
                      (index) => Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _currentPage == index ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? skipColor
                              : (isDark ? const Color(0xFF2A4535) : Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_currentPage < _slides.length - 1) {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        } else {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (_) => const LoginScreen()),
                          );
                        }
                      },
                      child: Text(_currentPage == _slides.length - 1 ? 'Bắt Đầu Ngay' : 'Tiếp Tục'),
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
}
