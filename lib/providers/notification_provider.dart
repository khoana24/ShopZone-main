import 'dart:async';
import 'package:flutter/material.dart';
import '../models/app_notification.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart'; // Bổ sung import NotificationService

/// Provider for notification state management
class NotificationProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<AppNotification> _notifications = [];
  bool _isLoading = false;
  String? _userId;
  StreamSubscription? _subscription;

  // Các biến hỗ trợ kiểm tra thông báo mới để bắn lên thanh trạng thái thiết bị
  bool _isFirstLoad = true;
  String? _lastLatestNotifId;

  // Getters
  List<AppNotification> get notifications => _notifications;
  bool get isLoading => _isLoading;
  int get unreadCount =>
      _notifications.where((n) => !n.isRead).length;

  /// Set user ID and listen to notifications
  void setUser(String userId) {
    if (_userId == userId) return;
    _userId = userId;
    _isFirstLoad = true; // Reset lại cờ khi đổi user
    _lastLatestNotifId = null;
    _listenToNotifications();
  }

  /// Listen to real-time notification updates
  void _listenToNotifications() {
    if (_userId == null) return;

    _subscription?.cancel();
    _isLoading = true;
    notifyListeners();

    _subscription = _firestoreService.getNotifications(_userId!).listen(
      (notifications) {
        if (notifications.isNotEmpty) {
          // Do danh sách đã được sắp xếp giảm dần theo thời gian tạo (mới nhất ở đầu)
          final latestNotif = notifications.first;

          // Nếu không phải lần tải đầu tiên và xuất hiện ID thông báo mới
          if (!_isFirstLoad &&
              _lastLatestNotifId != null &&
              latestNotif.id != _lastLatestNotifId) {
            // Kích hoạt hiển thị thông báo đẩy trên thanh trạng thái của thiết bị
            NotificationService.showNotification(
              id: latestNotif.id.hashCode, // Dùng hashCode để tạo ID số nguyên duy nhất
              title: latestNotif.title,
              body: latestNotif.body,
            );
          }
          _lastLatestNotifId = latestNotif.id;
        }

        _isFirstLoad = false; // Đánh dấu đã qua lần tải dữ liệu đầu tiên
        _notifications = notifications;
        _isLoading = false;
        notifyListeners();
      },
      onError: (error) {
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  /// Mark a single notification as read
  Future<void> markAsRead(String notificationId) async {
    await _firestoreService.markNotificationRead(notificationId);
  }

  /// Mark all notifications as read
  Future<void> markAllAsRead() async {
    if (_userId == null) return;
    await _firestoreService.markAllNotificationsRead(_userId!);
  }

  /// Clear state on logout
  void clearState() {
    _subscription?.cancel();
    _notifications = [];
    _userId = null;
    _isFirstLoad = true;
    _lastLatestNotifId = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}