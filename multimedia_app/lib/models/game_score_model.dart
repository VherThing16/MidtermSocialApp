import 'package:cloud_firestore/cloud_firestore.dart';

class GameScoreModel {
  final String userId;
  final int totalScore;
  final int totalSwipes;
  final int correctMatches;
  final int level;
  final int streak;
  final Timestamp lastPlayed;
  final List<String> achievements;

  GameScoreModel({
    required this.userId,
    this.totalScore = 0,
    this.totalSwipes = 0,
    this.correctMatches = 0,
    this.level = 1,
    this.streak = 0,
    required this.lastPlayed,
    this.achievements = const [],
  });

  factory GameScoreModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return GameScoreModel(
      userId: doc.id,
      totalScore: data['totalScore'] ?? 0,
      totalSwipes: data['totalSwipes'] ?? 0,
      correctMatches: data['correctMatches'] ?? 0,
      level: data['level'] ?? 1,
      streak: data['streak'] ?? 0,
      lastPlayed: data['lastPlayed'] ?? Timestamp.now(),
      achievements: List<String>.from(data['achievements'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'totalScore': totalScore,
      'totalSwipes': totalSwipes,
      'correctMatches': correctMatches,
      'level': level,
      'streak': streak,
      'lastPlayed': lastPlayed,
      'achievements': achievements,
    };
  }

  GameScoreModel copyWith({
    int? totalScore,
    int? totalSwipes,
    int? correctMatches,
    int? level,
    int? streak,
    Timestamp? lastPlayed,
    List<String>? achievements,
  }) {
    return GameScoreModel(
      userId: userId,
      totalScore: totalScore ?? this.totalScore,
      totalSwipes: totalSwipes ?? this.totalSwipes,
      correctMatches: correctMatches ?? this.correctMatches,
      level: level ?? this.level,
      streak: streak ?? this.streak,
      lastPlayed: lastPlayed ?? this.lastPlayed,
      achievements: achievements ?? this.achievements,
    );
  }

  double get accuracy {
    if (totalSwipes == 0) return 0.0;
    return correctMatches / totalSwipes;
  }

  int get nextLevelScore {
    return level * 100;
  }

  bool canLevelUp() {
    return totalScore >= nextLevelScore;
  }
}
