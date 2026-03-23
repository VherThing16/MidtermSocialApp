import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/level_definitions.dart';
import '../services/points_service.dart';

class PointsProvider with ChangeNotifier {
  final PointsService _pointsService = PointsService();

  Map<String, dynamic>? _userLevelInfo;
  int _userPoints = 0;
  bool _isLoading = false;
  List<DocumentSnapshot> _pointsTransactions = [];

  // Getters
  Map<String, dynamic>? get userLevelInfo => _userLevelInfo;
  int get userPoints => _userPoints;
  bool get isLoading => _isLoading;
  List<DocumentSnapshot> get pointsTransactions => _pointsTransactions;

  // Get current level
  int get currentLevel => _userLevelInfo?['currentLevel'] ?? 1;
  
  // Get level title
  String get levelTitle => _userLevelInfo?['levelTitle'] ?? 'Reader of the Beginning';
  
  // Get rank name
  String get rankName => _userLevelInfo?['rankName'] ?? 'Incarnation';
  
  // Get badge
  String get badge => _userLevelInfo?['badge'] ?? 'level_1_reader_icon.svg';
  
  // Get points to next level
  int get pointsToNextLevel => _userLevelInfo?['pointsToNextLevel'] ?? 200;
  
  // Get next level title
  String? get nextLevelTitle => _userLevelInfo?['nextLevelTitle'];
  
  // Get next level points required
  int? get nextLevelPointsRequired => _userLevelInfo?['nextLevelPointsRequired'];
  
  // Get progress percentage
  double get progressPercentage {
    if (nextLevelPointsRequired == null) return 1.0;
    int currentLevelThreshold = LevelDefinitions.getLevelThreshold(currentLevel);
    int nextLevelThreshold = nextLevelPointsRequired!;
    int pointsInCurrentLevel = _userPoints - currentLevelThreshold;
    int pointsNeededForNextLevel = nextLevelThreshold - currentLevelThreshold;
    
    if (pointsNeededForNextLevel <= 0) return 1.0;
    return (pointsInCurrentLevel / pointsNeededForNextLevel).clamp(0.0, 1.0);
  }
  
  // Check if user is constellation
  bool get isConstellation => LevelDefinitions.isConstellationLevel(currentLevel);
  
  // Check if user is fallen constellation
  bool get isFallenConstellation => _userLevelInfo?['isFallen'] ?? false;

  // Initialize points data for user
  Future<void> initializePointsData(String userId) async {
    _setLoading(true);
    try {
      // Sync user level
      await _pointsService.syncUserLevel(userId);
      
      // Get user level info
      _userLevelInfo = await _pointsService.getUserLevelInfo(userId);
      
      // Get user points
      _userPoints = await _pointsService.getUserPoints(userId);
      
      // Load points transactions
      await loadPointsTransactions(userId);
      
      notifyListeners();
    } catch (e) {
      debugPrint('Error initializing points data: $e');
    } finally {
      _setLoading(false);
    }
  }

  // Load points transactions
  Future<void> loadPointsTransactions(String userId) async {
    try {
      _pointsTransactions = await _pointsService.getUserPointsTransactions(userId);
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading points transactions: $e');
    }
  }

  // Update user points
  Future<void> updatePoints(String userId, int pointsChange, String reason) async {
    try {
      await _pointsService.updateUserPoints(userId, pointsChange, reason);
      
      // Refresh data
      await initializePointsData(userId);
    } catch (e) {
      debugPrint('Error updating points: $e');
    }
  }

  // Award points for post creation
  Future<void> awardPostCreationPoints(String userId) async {
    await updatePoints(userId, LevelDefinitions.pointValues['post_create']!, 'Post created');
  }

  // Award points for like received
  Future<void> awardLikePoints(String postOwnerId, String likerId, bool isConstellation) async {
    int points = isConstellation 
        ? LevelDefinitions.pointValues['sponsor_like']!
        : LevelDefinitions.pointValues['like']!;
    
    String reason = isConstellation ? 'Like from Constellation' : 'Like received';
    await updatePoints(postOwnerId, points, reason);
  }

  // Award points for comment received
  Future<void> awardCommentPoints(String postOwnerId, String commenterId, bool isConstellation) async {
    int points = isConstellation 
        ? LevelDefinitions.pointValues['sponsor_comment']!
        : LevelDefinitions.pointValues['comment']!;
    
    String reason = isConstellation ? 'Comment from Constellation' : 'Comment received';
    await updatePoints(postOwnerId, points, reason);
  }

  // Award points for save received
  Future<void> awardSavePoints(String postOwnerId, String saverId, bool isConstellation) async {
    int points = isConstellation 
        ? LevelDefinitions.pointValues['sponsor_save']!
        : LevelDefinitions.pointValues['save']!;
    
    String reason = isConstellation ? 'Save from Constellation' : 'Save received';
    await updatePoints(postOwnerId, points, reason);
  }

  // Award points for follow
  Future<void> awardFollowPoints(String userId) async {
    await updatePoints(userId, LevelDefinitions.pointValues['follow']!, 'New follower');
  }

  // Deduct points for unfollow
  Future<void> deductUnfollowPoints(String userId) async {
    await updatePoints(userId, LevelDefinitions.pointValues['unfollow']!, 'User unfollowed');
  }

  // Apply violation penalty
  Future<void> applyViolationPenalty(String userId) async {
    await updatePoints(userId, LevelDefinitions.pointValues['violation_penalty']!, 'Violation penalty');
  }

  // Refresh user points data
  Future<void> refreshPointsData(String userId) async {
    await initializePointsData(userId);
  }

  // Set loading state
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // Get level progress text
  String get progressText {
    if (nextLevelPointsRequired == null) return 'MAX LEVEL';
    return '$_userPoints / $nextLevelPointsRequired';
  }

  // Get points range text for current level
  String get pointsRangeText {
    Map<String, dynamic> levelInfo = LevelDefinitions.getLevelInfo(currentLevel);
    return levelInfo['pointsRange'] ?? '0 - 199';
  }

  // Get level description
  String get levelDescription {
    Map<String, dynamic> levelInfo = LevelDefinitions.getLevelInfo(currentLevel);
    return levelInfo['description'] ?? '';
  }
}
