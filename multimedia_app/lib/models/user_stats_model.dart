import 'package:cloud_firestore/cloud_firestore.dart';

class UserStatsModel {
  final int totalPoints;
  final int currentLevelPoints;
  final int pointsToNextLevel;
  final String currentRank;
  final String rankBadge;
  final bool isConstellation;
  final bool isFallenConstellation;
  final String? incarnationTitle;

  UserStatsModel({
    required this.totalPoints,
    required this.currentLevelPoints,
    required this.pointsToNextLevel,
    required this.currentRank,
    required this.rankBadge,
    this.isConstellation = false,
    this.isFallenConstellation = false,
    this.incarnationTitle,
  });

  factory UserStatsModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return UserStatsModel(
      totalPoints: data['totalPoints'] ?? 0,
      currentLevelPoints: data['currentLevelPoints'] ?? 0,
      pointsToNextLevel: data['pointsToNextLevel'] ?? 0,
      currentRank: data['currentRank'] ?? 'Level 1',
      rankBadge: data['rankBadge'] ?? '',
      isConstellation: data['isConstellation'] ?? false,
      isFallenConstellation: data['isFallenConstellation'] ?? false,
      incarnationTitle: data['incarnationTitle'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'totalPoints': totalPoints,
      'currentLevelPoints': currentLevelPoints,
      'pointsToNextLevel': pointsToNextLevel,
      'currentRank': currentRank,
      'rankBadge': rankBadge,
      'isConstellation': isConstellation,
      'isFallenConstellation': isFallenConstellation,
      'incarnationTitle': incarnationTitle,
    };
  }
}
