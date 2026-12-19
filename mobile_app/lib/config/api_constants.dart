import 'dart:io';
import 'package:flutter/foundation.dart';

class ApiConstants {
  // Base server URL
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:8000/api';
    } else if (Platform.isAndroid) {
      // 10.0.2.2 connects to host computer localhost in Android Emulator
      return 'http://10.0.2.2:8000/api';
    } else {
      // iOS Simulator, macOS, Windows desktop
      return 'http://127.0.0.1:8000/api';
    }
  }

  static String get serverOrigin {
    if (kIsWeb) return 'http://localhost:8000';
    if (Platform.isAndroid) return 'http://10.0.2.2:8000';
    return 'http://127.0.0.1:8000';
  }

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
