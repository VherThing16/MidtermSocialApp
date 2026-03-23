import 'package:cloud_firestore/cloud_firestore.dart';

enum PostActionType { delete, suspend, restore }

enum PostActionStatus { pending, approved, rejected }

class PostActionModel {
  final String id;
  final String postId;
  final String userId; // User who created the post
  final String moderatorId; // Moderator who took action
  final PostActionType actionType;
  final PostActionStatus status;
  final String reason;
  final Timestamp createdAt;
  final Timestamp? reviewedAt;
  final String? reviewNote;
  final String? petitionId; // If user petitioned

  PostActionModel({
    required this.id,
    required this.postId,
    required this.userId,
    required this.moderatorId,
    required this.actionType,
    required this.status,
    required this.reason,
    required this.createdAt,
    this.reviewedAt,
    this.reviewNote,
    this.petitionId,
  });

  factory PostActionModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    return PostActionModel(
      id: doc.id,
      postId: data['postId'] ?? '',
      userId: data['userId'] ?? '',
      moderatorId: data['moderatorId'] ?? '',
      actionType: _parseActionType(data['actionType']),
      status: _parseStatus(data['status']),
      reason: data['reason'] ?? '',
      createdAt: data['createdAt'] ?? Timestamp.now(),
      reviewedAt: data['reviewedAt'],
      reviewNote: data['reviewNote'],
      petitionId: data['petitionId'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'postId': postId,
      'userId': userId,
      'moderatorId': moderatorId,
      'actionType': actionType.name,
      'status': status.name,
      'reason': reason,
      'createdAt': createdAt,
      'reviewedAt': reviewedAt,
      'reviewNote': reviewNote,
      'petitionId': petitionId,
    };
  }

  static PostActionType _parseActionType(String? type) {
    switch (type) {
      case 'delete':
        return PostActionType.delete;
      case 'suspend':
        return PostActionType.suspend;
      case 'restore':
        return PostActionType.restore;
      default:
        return PostActionType.delete;
    }
  }

  static PostActionStatus _parseStatus(String? status) {
    switch (status) {
      case 'pending':
        return PostActionStatus.pending;
      case 'approved':
        return PostActionStatus.approved;
      case 'rejected':
        return PostActionStatus.rejected;
      default:
        return PostActionStatus.pending;
    }
  }
}

class PostPetitionModel {
  final String id;
  final String postActionId;
  final String userId; // User who created the petition
  final String reason;
  final Timestamp createdAt;
  final Timestamp? reviewedAt;
  final String? reviewNote;
  final PostActionStatus status;

  PostPetitionModel({
    required this.id,
    required this.postActionId,
    required this.userId,
    required this.reason,
    required this.createdAt,
    this.reviewedAt,
    this.reviewNote,
    this.status = PostActionStatus.pending,
  });

  factory PostPetitionModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    return PostPetitionModel(
      id: doc.id,
      postActionId: data['postActionId'] ?? '',
      userId: data['userId'] ?? '',
      reason: data['reason'] ?? '',
      createdAt: data['createdAt'] ?? Timestamp.now(),
      reviewedAt: data['reviewedAt'],
      reviewNote: data['reviewNote'],
      status: PostActionModel._parseStatus(data['status']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'postActionId': postActionId,
      'userId': userId,
      'reason': reason,
      'createdAt': createdAt,
      'reviewedAt': reviewedAt,
      'reviewNote': reviewNote,
      'status': status.name,
    };
  }
}
