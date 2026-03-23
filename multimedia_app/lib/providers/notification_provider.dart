import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/notification_service.dart';
import '../models/notification_model.dart';

class NotificationProvider extends ChangeNotifier {
  final NotificationService _notificationService = NotificationService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<NotificationModel> _notifications = [];
  int _unreadCount = 0;
  bool _isLoading = false;

  List<NotificationModel> get notifications => _notifications;
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;

  Future<void> fetchNotifications() async {
    if (_auth.currentUser == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      _notifications.clear();
      
      _notificationService.getUserNotificationsStream(_auth.currentUser!.uid).listen(
        (snapshot) {
          _notifications = snapshot.docs
              .map((doc) => NotificationModel.fromFirestore(doc))
              .toList();
          
          _updateUnreadCount();
          _setLoading(false);
        },
        onError: (error) {
          _errorMessage = 'Error loading notifications: $error';
          _setLoading(false);
        },
      );
    } catch (e) {
      _errorMessage = 'Error loading notifications: $e';
      _setLoading(false);
    }
  }

  Future<void> markAsRead(String notificationId) async {
    try {
      await _notificationService.markAsRead(notificationId);
      
      // Update local state
      int index = _notifications.indexWhere((n) => n.id == notificationId);
      if (index != -1) {
        _notifications[index] = _notifications[index].copyWith(isRead: true);
        _updateUnreadCount();
      }
    } catch (e) {
      _errorMessage = 'Error marking notification as read: $e';
      notifyListeners();
    }
  }

  Future<void> markAllAsRead() async {
    if (_auth.currentUser == null) return;

    try {
      await _notificationService.markAllAsRead(_auth.currentUser!.uid);
      
      // Update local state
      for (int i = 0; i < _notifications.length; i++) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
      }
      _updateUnreadCount();
    } catch (e) {
      _errorMessage = 'Error marking all notifications as read: $e';
      notifyListeners();
    }
  }

  Future<void> refreshUnreadCount() async {
    if (_auth.currentUser == null) return;

    try {
      _unreadCount = await _notificationService.getUnreadCount(_auth.currentUser!.uid);
      notifyListeners();
    } catch (e) {
      print('Error refreshing unread count: $e');
    }
  }

  void _updateUnreadCount() {
    _unreadCount = _notifications.where((n) => !n.isRead).length;
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
