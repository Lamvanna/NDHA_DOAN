import 'package:flutter/material.dart';
import '../services/api_service.dart';

/// Shared state for user notifications and unread badge count across the app.
class NotificationProvider extends ChangeNotifier {
  final ApiService _apiService;

  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = false;
  int? _loadedForUserId;

  NotificationProvider(this._apiService);

  List<Map<String, dynamic>> get notifications => List.unmodifiable(_notifications);
  bool get isLoading => _isLoading;
  int get totalCount => _notifications.length;
  int get unreadCount =>
      _notifications.where((n) => !(n['is_read'] as bool? ?? true)).length;

  /// Syncs notifications whenever the signed-in user changes.
  void syncUser(int? userId) {
    if (userId == null) {
      if (_loadedForUserId != null || _notifications.isNotEmpty) {
        _loadedForUserId = null;
        Future.microtask(() {
          _notifications = [];
          _isLoading = false;
          notifyListeners();
        });
      }
      return;
    }

    if (userId != _loadedForUserId) {
      _loadedForUserId = userId;
      Future.microtask(() => loadNotifications());
    }
  }

  Future<void> loadNotifications() async {
    _isLoading = true;
    notifyListeners();

    final notifs = await _apiService.getNotifications();
    _notifications = notifs;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> markAsRead(int id) async {
    final index = _notifications.indexWhere((n) => n['id'] == id);
    if (index != -1 && _notifications[index]['is_read'] != true) {
      _notifications[index] = {..._notifications[index], 'is_read': true};
      notifyListeners();
    }
    await _apiService.markNotificationRead(id);
  }

  Future<void> markAllAsRead() async {
    _notifications = _notifications
        .map((n) => {...n, 'is_read': true})
        .toList();
    notifyListeners();
    await _apiService.markAllNotificationsRead();
  }

  Future<void> deleteNotification(int id) async {
    _notifications.removeWhere((n) => n['id'] == id);
    notifyListeners();
    await _apiService.deleteNotification(id);
  }
}
