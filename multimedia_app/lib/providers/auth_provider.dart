import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../services/user_cleanup_service.dart';

class AuthProvider with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirestoreService _firestoreService = FirestoreService();

  User? _user;
  UserModel? _userModel;
  bool _isLoading = false;
  String? _errorMessage;

  User? get user => _user;
  UserModel? get userModel => _userModel;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;

  AuthProvider();

  void initializeAuthListener() {
    _auth.authStateChanges().listen((User? user) {
      debugPrint('Auth state changed: user = ${user?.uid}');
      _user = user;
      if (user != null) {
        _loadUserData();
      } else {
        _userModel = null;
      }
      notifyListeners();
      debugPrint('Notified listeners, isAuthenticated = $isAuthenticated');
    });
  }

  Future<void> _loadUserData() async {
    if (_user == null) return;

    try {
      _userModel = await _firestoreService.getUserData(_user!.uid);
    } catch (e) {
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      _errorMessage = _getErrorMessage(e);
    } catch (e) {
      _errorMessage = 'An unexpected error occurred';
    }

    _setLoading(false);
  }

  Future<void> signUp(
    String email,
    String password,
    String username,
    String bio,
  ) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      UserModel userModel = UserModel(
        uid: result.user!.uid,
        email: email,
        username: username,
        bio: bio,
        createdAt: Timestamp.now(),
        points: 0,
        isModerator: false,
      );

      await _firestoreService.createUserData(userModel);
    } on FirebaseAuthException catch (e) {
      _errorMessage = _getErrorMessage(e);
    } catch (e) {
      _errorMessage = 'An unexpected error occurred';
    }

    _setLoading(false);
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      _errorMessage = 'Error signing out';
    }
  }

  Future<void> resetPassword(String email) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      _errorMessage = _getErrorMessage(e);
    } catch (e) {
      _errorMessage = 'An unexpected error occurred';
    }

    _setLoading(false);
  }

  Future<void> updateProfile({
    String? username,
    String? bio,
    String? profileImageUrl,
    String? profileImageBase64,
  }) async {
    if (_userModel == null) {
      debugPrint('updateProfile: _userModel is null, returning');
      return;
    }

    debugPrint(
      'updateProfile called with: username=$username, profileImageBase64 length=${profileImageBase64?.length}',
    );
    _setLoading(true);
    _errorMessage = null;

    try {
      UserModel updatedModel = _userModel!.copyWith(
        username: username,
        bio: bio,
        profileImageUrl: profileImageUrl,
        profileImageBase64: profileImageBase64,
      );

      debugPrint('Calling _firestoreService.updateUserData');
      await _firestoreService.updateUserData(updatedModel);
      debugPrint('_firestoreService.updateUserData completed');

      _userModel = updatedModel;
      debugPrint('Local _userModel updated, calling notifyListeners');
      notifyListeners();
      debugPrint('notifyListeners completed');
    } catch (e) {
      debugPrint('Error in updateProfile: $e');
      _errorMessage = 'Error updating profile';
    }

    _setLoading(false);
    debugPrint('updateProfile method completed');
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _auth.currentUser?.reauthenticateWithCredential(
        EmailAuthProvider.credential(
          email: _userModel?.email ?? '',
          password: currentPassword,
        ),
      );

      await _auth.currentUser?.updatePassword(newPassword);
    } catch (e) {
      throw Exception('Failed to change password: $e');
    }
  }

  Future<void> toggleSubscription() async {
    if (_userModel == null) return;

    try {
      UserModel updatedModel = _userModel!.copyWith(
        isSubscribed: !_userModel!.isSubscribed,
      );

      await _firestoreService.updateUserData(updatedModel);
      _userModel = updatedModel;
      notifyListeners();
    } catch (e) {
      throw Exception('Failed to update subscription: $e');
    }
  }

  Future<void> refreshUserData() async {
    await _loadUserData();
  }

  Future<void> refreshUserPoints() async {
    if (_user == null) return;

    try {
      // Refresh only the points from Firestore
      final updatedUserModel = await _firestoreService.getUserData(_user!.uid);

      if (updatedUserModel != null && _userModel != null) {
        final newPoints = updatedUserModel.points;
        if (_userModel!.points != newPoints) {
          _userModel = updatedUserModel;
          notifyListeners();
          debugPrint('User points refreshed: $newPoints');
        }
      }
    } catch (e) {
      debugPrint('Error refreshing user points: $e');
    }
  }

  Future<void> deleteAccount() async {
    if (_user == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      final cleanupService = UserCleanupService();

      // Soft delete user account and handle their posts
      await cleanupService.deleteUserAccount(_user!.uid);

      // Sign out after deletion
      await _auth.signOut();

      _user = null;
      _userModel = null;

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to delete account: $e';
      _setLoading(false);
      rethrow;
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  String _getErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'Password is too weak';
      case 'email-already-in-use':
        return 'Email already exists';
      case 'user-not-found':
        return 'Email not found';
      case 'wrong-password':
        return 'Incorrect password';
      case 'invalid-email':
        return 'Invalid email';
      default:
        return 'Login failed';
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
