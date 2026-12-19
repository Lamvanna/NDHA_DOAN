import 'package:flutter/material.dart';

/// Hệ thống thiết kế Nature & Mekong Heritage - Mekong Food AI
/// Kết hợp màu xanh lá thiên nhiên, trắng kem, cam ấm và nâu đất truyền thống Nam Bộ.
class AppTheme {
  // 1. BẢNG MÀU CHỦ ĐẠO
  static const Color primaryGreen = Color(0xFF28613F); // Xanh lá chủ đạo (Primary: Logo, nút chính, nav, tiêu đề)
  static const Color creamWhite = Color(0xFFFFFFF5);   // Trắng kem (Background: Nền màn hình, nội dung, card)
  static const Color accentOrange = Color(0xFFF39A35); // Cam nhấn (Accent: Nút phụ, biểu tượng, đánh giá, điểm nhấn)
  static const Color earthBrown = Color(0xFF79543A);   // Nâu đất (Secondary: Nội dung văn hóa, mô tả truyền thống)

  // 2. MÀU SẮC BỔ TRỢ
  static const Color primaryLight = Color(0xFFE8F1E5); // Xanh lá nhạt (Nền danh mục, chip nền)
  static const Color primaryDark = Color(0xFF19452D);  // Xanh đậm (Chữ chính và trạng thái nhấn)
  static const Color accentLight = Color(0xFFFCE9D0);  // Cam nhạt (Nền nhãn, badge, tag)
  static const Color accentYellow = Color(0xFFFFF4D6); // Vàng nhạt (Điểm nhấn nhẹ)
  static const Color textMuted = Color(0xFF555D56);    // Xám chữ (Nội dung phụ, mô tả)
  static const Color borderLight = Color(0xFFE7E8DE);  // Viền nhạt (Viền card, input)
  static const Color errorRed = Color(0xFFD94B43);     // Đỏ cảnh báo (Lỗi và cảnh báo)

  // Alias & Tokens
  static const Color textDark = primaryDark;           // Chữ chính đậm màu xanh sẫm
  static const Color cardBg = Colors.white;            // Nền thẻ card
  static const Color khmerPurple = Color(0xFF7B1FA2);  // Màu hoa văn Khmer

  // Linear Gradients chuẩn Mekong Heritage
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF28613F), Color(0xFF19452D)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFFF39A35), Color(0xFFD97706)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient bannerGradient = LinearGradient(
    colors: [Color(0xFF28613F), Color(0xFF19452D)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient warmBannerGradient = LinearGradient(
    colors: [Color(0xFFFFF4D6), Color(0xFFFCE9D0)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Light Theme
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: creamWhite,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryGreen,
        primary: primaryGreen,
        onPrimary: Colors.white,
        secondary: earthBrown,
        tertiary: accentOrange,
        background: creamWhite,
        surface: cardBg,
        onSurface: textDark,
        onBackground: textDark,
        brightness: Brightness.light,
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: textDark),
        bodyMedium: TextStyle(color: textDark),
        bodySmall: TextStyle(color: textMuted),
        titleMedium: TextStyle(color: textDark, fontWeight: FontWeight.bold),
        titleLarge: TextStyle(color: textDark, fontWeight: FontWeight.bold),
        titleSmall: TextStyle(color: textDark, fontWeight: FontWeight.bold),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: creamWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: primaryDark),
        titleTextStyle: TextStyle(
          color: primaryDark,
          fontSize: 18,
          fontWeight: FontWeight.bold,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderLight, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          elevation: 2,
          shadowColor: primaryGreen.withOpacity(0.35),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryGreen,
          side: const BorderSide(color: primaryGreen, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primaryGreen, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: errorRed, width: 1.5),
        ),
        hintStyle: const TextStyle(color: textMuted, fontSize: 14),
      ),
    );
  }

  // Dark Theme
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFF14241B), // Xanh đen đậm tự nhiên
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryGreen,
        primary: const Color(0xFF5DB07E),
        onPrimary: const Color(0xFF14241B),
        secondary: const Color(0xFFD4A373),
        tertiary: accentOrange,
        background: const Color(0xFF14241B),
        surface: const Color(0xFF1E3326),
        onSurface: Colors.white,
        onBackground: Colors.white,
        brightness: Brightness.dark,
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: Colors.white),
        bodyMedium: TextStyle(color: Colors.white),
        bodySmall: TextStyle(color: Color(0xFFA5B2A8)),
        titleMedium: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        titleLarge: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        titleSmall: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF1E3326),
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF1E3326),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF2A4535), width: 1),
        ),
      ),
    );
  }
}
