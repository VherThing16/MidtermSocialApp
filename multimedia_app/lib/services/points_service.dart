import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import '../core/level_definitions.dart';
import '../models/user_model.dart';

class PointsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Update user points and handle level changes
  Future<void> updateUserPoints(
    String userId,
    int pointsChange,
    String reason,
  ) async {
    if (_auth.currentUser == null) return;

    try {
      DocumentReference userRef = _firestore.collection('users').doc(userId);
      DocumentSnapshot userDoc = await userRef.get();

      if (!userDoc.exists) return;

      UserModel currentUser = UserModel.fromFirestore(userDoc);
      int currentPoints = currentUser.points;
      int newPoints = (currentPoints + pointsChange)
          .clamp(0, double.infinity)
          .toInt();

      // Get current and new level
      int currentLevel = LevelDefinitions.getUserLevel(currentPoints);
      int newLevel = LevelDefinitions.getUserLevel(newPoints);

      // Update user points
      await userRef.update({'points': newPoints});

      // Create/update user level document
      await _updateUserLevel(userId, newPoints, newLevel);

      // Create points transaction record
      await _createPointsTransaction(userId, pointsChange, reason, newPoints);

      // Check for level up
      if (newLevel > currentLevel) {
        await _handleLevelUp(userId, newLevel, currentLevel);
      } else if (newLevel < currentLevel) {
        await _handleLevelDown(userId, newLevel, currentLevel);
      }

      // Notify AuthProvider to refresh points
      await _notifyAuthProviderPointsUpdate(userId);
    } catch (e) {
      throw Exception('Failed to update points: $e');
    }
  }

  // Notify AuthProvider to refresh points
  Future<void> _notifyAuthProviderPointsUpdate(String userId) async {
    try {
      // This is a simple way to notify the AuthProvider
      // In a real app, you might use a callback or event system
      debugPrint('Points updated for user: $userId');
    } catch (e) {
      debugPrint('Error notifying auth provider: $e');
    }
  }

  // Update user level document
  Future<void> _updateUserLevel(
    String userId,
    int totalPoints,
    int currentLevel,
  ) async {
    Map<String, dynamic> levelInfo = LevelDefinitions.getCurrentLevelInfo(
      totalPoints,
    );
    Map<String, dynamic> nextLevelInfo = LevelDefinitions.getNextLevel(
      currentLevel,
    );

    await _firestore.collection('user_levels').doc(userId).set({
      'userId': userId,
      'totalPoints': totalPoints,
      'currentLevel': currentLevel,
      'levelTitle': levelInfo['title'],
      'levelDescription': levelInfo['description'],
      'badge': levelInfo['badge'],
      'rankName': levelInfo['rankName'],
      'isFallen': levelInfo['isFallen'] ?? false,
      'nextLevelTitle': nextLevelInfo['nextLevelTitle'],
      'nextLevelPointsRequired': nextLevelInfo['nextLevelPointsRequired'],
      'pointsToNextLevel': nextLevelInfo['nextLevelPointsRequired'] != null
          ? (nextLevelInfo['nextLevelPointsRequired'] - totalPoints)
          : 0,
      'updatedAt': Timestamp.now(),
      'levelUpAt': currentLevel > 1 ? Timestamp.now() : null,
    }, SetOptions(merge: true));
  }

  // Create points transaction record
  Future<void> _createPointsTransaction(
    String userId,
    int pointsChange,
    String reason,
    int newTotal,
  ) async {
    await _firestore.collection('points_transactions').add({
      'userId': userId,
      'pointsChange': pointsChange,
      'reason': reason,
      'newTotal': newTotal,
      'timestamp': Timestamp.now(),
    });
  }

  // Handle level up
  Future<void> _handleLevelUp(
    String userId,
    int newLevel,
    int previousLevel,
  ) async {
    Map<String, dynamic> levelInfo = LevelDefinitions.getLevelInfo(newLevel);

    // Create level up notification
    await _firestore.collection('notifications').add({
      'userId': userId,
      'type': 'level_up',
      'title': 'Level Up! 🎉',
      'message':
          'Congratulations! You\'ve reached Level $newLevel: ${levelInfo['title']}',
      'data': {
        'newLevel': newLevel,
        'previousLevel': previousLevel,
        'levelTitle': levelInfo['title'],
        'badge': levelInfo['badge'],
      },
      'isRead': false,
      'createdAt': Timestamp.now(),
    });

    // Check if user became constellation (level 6+)
    if (newLevel >= 6 && previousLevel < 6) {
      await _firestore.collection('notifications').add({
        'userId': userId,
        'type': 'constellation_unlock',
        'title': 'Constellation Status Unlocked! ⭐',
        'message':
            'You\'ve become a Constellation! Your interactions now provide bonus points to others.',
        'data': {
          'constellationLevel': newLevel,
          'rankName': levelInfo['rankName'],
        },
        'isRead': false,
        'createdAt': Timestamp.now(),
      });
    }
  }

  // Handle level down (fallen constellation)
  Future<void> _handleLevelDown(
    String userId,
    int newLevel,
    int previousLevel,
  ) async {
    Map<String, dynamic> levelInfo = LevelDefinitions.getLevelInfo(newLevel);

    // Create level down notification
    await _firestore.collection('notifications').add({
      'userId': userId,
      'type': 'level_down',
      'title': 'Level Changed',
      'message': 'You\'ve moved to Level $newLevel: ${levelInfo['title']}',
      'data': {
        'newLevel': newLevel,
        'previousLevel': previousLevel,
        'levelTitle': levelInfo['title'],
        'badge': levelInfo['badge'],
      },
      'isRead': false,
      'createdAt': Timestamp.now(),
    });

    // Check if user became fallen constellation
    if (previousLevel >= 6 && newLevel < 6) {
      await _firestore.collection('notifications').add({
        'userId': userId,
        'type': 'fallen_constellation',
        'title': 'Fallen Constellation',
        'message':
            'You\'ve lost your Constellation status. Regain it by earning more points!',
        'data': {
          'previousConstellationLevel': previousLevel,
          'currentLevel': newLevel,
        },
        'isRead': false,
        'createdAt': Timestamp.now(),
      });
    }
  }

  // Get user current level info
  Future<Map<String, dynamic>?> getUserLevelInfo(String userId) async {
    try {
      DocumentSnapshot levelDoc = await _firestore
          .collection('user_levels')
          .doc(userId)
          .get();
      return levelDoc.exists ? levelDoc.data() as Map<String, dynamic> : null;
    } catch (e) {
      return null;
    }
  }

  // Get user points transactions
  Future<List<DocumentSnapshot>> getUserPointsTransactions(
    String userId, {
    int limit = 50,
  }) async {
    QuerySnapshot snapshot = await _firestore
        .collection('points_transactions')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs;
  }

  // Award points for post creation
  Future<void> awardPostCreationPoints(String userId) async {
    await updateUserPoints(
      userId,
      LevelDefinitions.pointValues['post_create']!,
      'Post created',
    );
  }

  // Award points for like received
  Future<void> awardLikePoints(
    String postOwnerId,
    String likerId,
    bool isConstellation,
  ) async {
    int points = isConstellation
        ? LevelDefinitions.pointValues['sponsor_like']!
        : LevelDefinitions.pointValues['like']!;

    String reason = isConstellation
        ? 'Like from Constellation'
        : 'Like received';
    await updateUserPoints(postOwnerId, points, reason);
  }

  // Award points for comment received
  Future<void> awardCommentPoints(
    String postOwnerId,
    String commenterId,
    bool isConstellation,
  ) async {
    int points = isConstellation
        ? LevelDefinitions.pointValues['sponsor_comment']!
        : LevelDefinitions.pointValues['comment']!;

    String reason = isConstellation
        ? 'Comment from Constellation'
        : 'Comment received';
    await updateUserPoints(postOwnerId, points, reason);
  }

  // Award points for save received
  Future<void> awardSavePoints(
    String postOwnerId,
    String saverId,
    bool isConstellation,
  ) async {
    int points = isConstellation
        ? LevelDefinitions.pointValues['sponsor_save']!
        : LevelDefinitions.pointValues['save']!;

    String reason = isConstellation
        ? 'Save from Constellation'
        : 'Save received';
    await updateUserPoints(postOwnerId, points, reason);
  }

  // Award points for follow
  Future<void> awardFollowPoints(String userId) async {
    await updateUserPoints(
      userId,
      LevelDefinitions.pointValues['follow']!,
      'New follower',
    );
  }

  // Deduct points for unfollow
  Future<void> deductUnfollowPoints(String userId) async {
    await updateUserPoints(
      userId,
      LevelDefinitions.pointValues['unfollow']!,
      'User unfollowed',
    );
  }

  // Award challenge approval points
  Future<void> awardChallengeApprovalPoints(String userId) async {
    await updateUserPoints(
      userId,
      LevelDefinitions.pointValues['challenge_approve']!,
      'Challenge approved',
    );
  }

  // Award challenge rejection points
  Future<void> awardChallengeRejectionPoints(String userId) async {
    await updateUserPoints(
      userId,
      LevelDefinitions.pointValues['challenge_reject']!,
      'Challenge rejected',
    );
  }

  // Apply violation penalty
  Future<void> applyViolationPenalty(String userId) async {
    await updateUserPoints(
      userId,
      LevelDefinitions.pointValues['violation_penalty']!,
      'Violation penalty',
    );
  }

  // Get user's current points from user document
  Future<int> getUserPoints(String userId) async {
    try {
      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get();
      if (userDoc.exists) {
        return (userDoc.data() as Map<String, dynamic>)['points'] ?? 0;
      }
      return 0;
    } catch (e) {
      return 0;
    }
  }

  // Sync user level (call this when user logs in)
  Future<void> syncUserLevel(String userId) async {
    try {
      int currentPoints = await getUserPoints(userId);
      int currentLevel = LevelDefinitions.getUserLevel(currentPoints);
      await _updateUserLevel(userId, currentPoints, currentLevel);
    } catch (e) {
      // Handle error silently for now
    }
  }
}
