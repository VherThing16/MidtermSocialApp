import 'package:flutter/foundation.dart';
import '../models/user_stats_model.dart';
import '../services/level_service.dart';

class LevelProvider with ChangeNotifier {
  UserStatsModel? _userStats;
  bool _isLoading = false;
  String? _errorMessage;

  UserStatsModel? get userStats => _userStats;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadUserStats(String userId) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      _userStats = await LevelService().getUserStats(userId);
    } catch (e) {
      _errorMessage = 'Error loading user stats: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateUserStats(String userId) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      await LevelService().updateUserLevel(userId);
      if (_userStats != null) {
        _userStats = await LevelService().getUserStats(userId);
      }
    } catch (e) {
      _errorMessage = 'Error updating user stats: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<void> awardPoints(String userId, int points, {String? reason}) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      await LevelService().awardPoints(userId, points, reason: reason);
      if (_userStats != null) {
        _userStats = await LevelService().getUserStats(userId);
      }
    } catch (e) {
      _errorMessage = 'Error awarding points: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deductPoints(String userId, int points, {String? reason}) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      await LevelService().deductPoints(userId, points, reason: reason);
      if (_userStats != null) {
        _userStats = await LevelService().getUserStats(userId);
      }
    } catch (e) {
      _errorMessage = 'Error deducting points: $e';
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    if (_isLoading != loading) {
      _isLoading = loading;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }
}
