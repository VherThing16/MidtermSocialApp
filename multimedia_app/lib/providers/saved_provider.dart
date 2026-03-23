import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';

class SavedProvider with ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final NotificationService _notificationService = NotificationService();

  final Set<String> _savedPostIds = {};
  bool _isLoading = false;
  String? _errorMessage;

  Set<String> get savedPostIds => _savedPostIds;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool isSaved(String postId) {
    return _savedPostIds.contains(postId);
  }

  Future<void> fetchSavedPosts() async {
    if (_auth.currentUser == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      List<DocumentSnapshot> savedDocs = await _firestoreService.getSavedPosts(
        _auth.currentUser!.uid,
      );
      _savedPostIds.clear();
      for (var doc in savedDocs) {
        _savedPostIds.add(doc.id);
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error fetching saved posts';
    }

    _setLoading(false);
  }

  Future<void> toggleSave(String postId) async {
    if (_auth.currentUser == null) return;

    try {
      if (_savedPostIds.contains(postId)) {
        _savedPostIds.remove(postId);
        await _firestoreService.unsavePost(_auth.currentUser!.uid, postId);
      } else {
        _savedPostIds.add(postId);
        await _firestoreService.savePost(_auth.currentUser!.uid, postId);

        // Create save notification
        await _notificationService.createSaveNotification(
          postId,
          _auth.currentUser!.uid,
        );
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error toggling save';
      notifyListeners();
    }
  }

  Future<void> clearSaved() async {
    if (_auth.currentUser == null) return;

    try {
      await _firestoreService.clearSavedPosts(_auth.currentUser!.uid);
      _savedPostIds.clear();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error clearing saved posts';
    }
  }

  int get savedCount => _savedPostIds.length;

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
