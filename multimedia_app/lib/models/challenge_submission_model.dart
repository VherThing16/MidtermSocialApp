import 'package:cloud_firestore/cloud_firestore.dart';

class ChallengeSubmissionModel {
  final String id;
  final String challengeId;
  final String userId;
  final String username;
  final String postId; // The post submitted for the challenge
  final Timestamp submittedAt;
  final bool isSelected; // Whether this submission was selected as winner
  final Timestamp? selectedAt;
  final String? selectedBy; // Moderator who selected this submission

  ChallengeSubmissionModel({
    required this.id,
    required this.challengeId,
    required this.userId,
    required this.username,
    required this.postId,
    required this.submittedAt,
    this.isSelected = false,
    this.selectedAt,
    this.selectedBy,
  });

  factory ChallengeSubmissionModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    return ChallengeSubmissionModel(
      id: doc.id,
      challengeId: data['challengeId'] ?? '',
      userId: data['userId'] ?? '',
      username: data['username'] ?? '',
      postId: data['postId'] ?? '',
      submittedAt: data['submittedAt'] ?? Timestamp.now(),
      isSelected: data['isSelected'] ?? false,
      selectedAt: data['selectedAt'],
      selectedBy: data['selectedBy'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'challengeId': challengeId,
      'userId': userId,
      'username': username,
      'postId': postId,
      'submittedAt': submittedAt,
      'isSelected': isSelected,
      'selectedAt': selectedAt,
      'selectedBy': selectedBy,
    };
  }
}
