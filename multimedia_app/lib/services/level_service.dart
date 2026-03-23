import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../core/level_definitions.dart';
import '../models/user_stats_model.dart';

class LevelService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> awardPoints(String userId, int points, {String? reason}) async {
    try {
      debugPrint(
        '🎯 LevelService: Awarding $points points to user $userId for reason: $reason',
      );
      final userRef = _firestore.collection('users').doc(userId);
      final userDoc = await userRef.get();

      if (!userDoc.exists) {
        debugPrint('📝 Creating new user document for $userId');
        await userRef.set({
          'points': points,
          'totalPoints': points,
          'createdAt': FieldValue.serverTimestamp(),
        });
        debugPrint('✅ User document created successfully');
      } else {
        debugPrint('📝 Updating existing user document for $userId');
        await userRef.update({
          'points': FieldValue.increment(points),
          'totalPoints': FieldValue.increment(points),
        });
        debugPrint('✅ User document updated successfully');
      }

      // Create point history entry
      debugPrint('📊 Creating point history entry');
      await _firestore.collection('point_history').add({
        'userId': userId,
        'points': points,
        'reason': reason ?? 'General activity',
        'timestamp': FieldValue.serverTimestamp(),
      });
      debugPrint('✅ Point history entry created successfully');
    } catch (e) {
      debugPrint('❌ LevelService error: $e');
      throw Exception('Error awarding points: $e');
    }
  }

  Future<void> deductPoints(String userId, int points, {String? reason}) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'points': FieldValue.increment(-points),
        'totalPoints': FieldValue.increment(-points),
      });

      // Create point history entry
      await _firestore.collection('point_history').add({
        'userId': userId,
        'points': -points,
        'reason': reason ?? 'Penalty deduction',
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Error deducting points: $e');
    }
  }

  Future<UserStatsModel> getUserStats(String userId) async {
    try {
      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get();
      if (!userDoc.exists) {
        return UserStatsModel(
          totalPoints: 0,
          currentLevelPoints: 0,
          pointsToNextLevel: 500,
          currentRank: 'Level 1',
          rankBadge: 'dormant_icon.svg',
          isConstellation: false,
          isFallenConstellation: false,
          incarnationTitle: 'Dormant Incarnation',
        );
      }

      Map userData = userDoc.data() as Map<String, dynamic>;
      int totalPoints = userData['totalPoints'] ?? 0;
      int currentLevel = _calculateUserLevel(totalPoints);
      var levelInfo = LevelDefinitions.getLevelInfo(currentLevel);
      int currentLevelPoints =
          (totalPoints -
                  (LevelDefinitions.levelThresholds[(currentLevel - 1)
                          .toString()] ??
                      0))
              .toInt();
      int pointsToNextLevel = 0;
      int? threshold =
          LevelDefinitions.levelThresholds[currentLevel.toString()];
      if (threshold != null && totalPoints < threshold) {
        pointsToNextLevel = threshold - totalPoints;
      }

      return UserStatsModel(
        totalPoints: totalPoints,
        currentLevelPoints: currentLevelPoints,
        pointsToNextLevel: pointsToNextLevel,
        currentRank: LevelDefinitions.getRankTitle(currentLevel),
        rankBadge: levelInfo['badge'],
        isConstellation: LevelDefinitions.isConstellationLevel(currentLevel),
        isFallenConstellation: LevelDefinitions.isFallenConstellation(
          currentLevel,
          totalPoints,
        ),
        incarnationTitle: levelInfo['title'],
      );
    } catch (e) {
      throw Exception('Error getting user stats: $e');
    }
  }

  int _calculateUserLevel(int totalPoints) {
    for (int i = 11; i >= 1; i--) {
      int? threshold = LevelDefinitions.levelThresholds[i.toString()];
      if (threshold != null && totalPoints >= threshold) {
        return i;
      }
    }
    return 1; // Default to level 1
  }

  Future<void> updateUserLevel(String userId) async {
    try {
      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get();
      if (userDoc.exists) {
        Map userData = userDoc.data() as Map<String, dynamic>;
        int totalPoints = userData['totalPoints'] ?? 0;
        int newLevel = _calculateUserLevel(totalPoints);

        var levelInfo = LevelDefinitions.getLevelInfo(newLevel);
        bool isConstellation = LevelDefinitions.isConstellationLevel(newLevel);
        bool isFallenConstellation = LevelDefinitions.isFallenConstellation(
          newLevel,
          totalPoints,
        );

        await _firestore.collection('users').doc(userId).update({
          'currentLevel': newLevel,
          'rankBadge': levelInfo['badge'],
          'isConstellation': isConstellation,
          'isFallenConstellation': isFallenConstellation,
          'incarnationTitle': levelInfo['title'],
        });
      }
    } catch (e) {
      throw Exception('Error updating user level: $e');
    }
  }
}
