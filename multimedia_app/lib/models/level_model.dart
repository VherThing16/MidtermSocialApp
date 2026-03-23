import 'package:cloud_firestore/cloud_firestore.dart';

class LevelModel {
  final int level;
  final String title;
  final String description;
  final int pointsRequired;
  final String badge;
  final String? nextLevelTitle;
  final int? nextLevelPointsRequired;

  LevelModel({
    required this.level,
    required this.title,
    required this.description,
    required this.pointsRequired,
    required this.badge,
    this.nextLevelTitle,
    this.nextLevelPointsRequired,
  });

  factory LevelModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return LevelModel(
      level: data['level'] ?? 1,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      pointsRequired: data['pointsRequired'] ?? 0,
      badge: data['badge'] ?? '',
      nextLevelTitle: data['nextLevelTitle'],
      nextLevelPointsRequired: data['nextLevelPointsRequired'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'level': level,
      'title': title,
      'description': description,
      'pointsRequired': pointsRequired,
      'badge': badge,
      'nextLevelTitle': nextLevelTitle,
      'nextLevelPointsRequired': nextLevelPointsRequired,
    };
  }
}
