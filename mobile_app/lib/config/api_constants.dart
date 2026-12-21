import 'dart:io';
import 'package:flutter/foundation.dart';

class ApiConstants {
  // Điền URL Render sau khi deploy (ví dụ: 'https://mekong-food-ai.onrender.com')
  // hoặc truyền lúc build/chạy: --dart-define=API_ORIGIN=https://...
  static const String productionOrigin = String.fromEnvironment(
    'API_ORIGIN',
    defaultValue: '',
  );

  static String get serverOrigin {
    final trimmed = productionOrigin.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isNotEmpty) return trimmed;
    if (kIsWeb) return 'http://localhost:8000';
    if (Platform.isAndroid) return 'http://10.0.2.2:8000';
    return 'http://127.0.0.1:8000';
  }

  // Base server URL
  static String get baseUrl => '$serverOrigin/api';

  // Auth endpoints
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String forgotPassword = '/auth/forgot-password';
  static const String me = '/auth/me';

  // Foods endpoints
  static const String foods = '/foods';
  static const String categories = '/categories';
  static const String provinces = '/provinces';

  // AI Recognition endpoints
  static const String predict = '/recognition/predict';
  static const String history = '/recognition/history';

  // Favorites & Feedbacks
  static const String favorites = '/favorites';
  static const String userProfile = '/users/profile';
  static const String changePassword = '/users/change-password';
  static const String feedbacks = '/feedbacks';
  static const String notifications = '/notifications';
}
