import 'package:cloud_firestore/cloud_firestore.dart';

enum MediaType { image, video }

class PostModel {
  final String id;
  final String userId;
  final String caption;
  final String mediaUrl;
  final String mediaType;
  final int likeCount;
  final int saveCount;
  final int commentCount;
  final String challengeId;
  final List<String> tags;
  final Timestamp createdAt;
  final bool isAnnouncement;
  final bool isSuspended;
  final bool isDeleted;
  final String? suspensionReason;
  final String? deletionReason;
  final Timestamp? suspendedAt;
  final Timestamp? deletedAt;

  PostModel({
    required this.id,
    required this.userId,
    required this.caption,
    required this.mediaUrl,
    required this.mediaType,
    this.likeCount = 0,
    this.saveCount = 0,
    this.commentCount = 0,
    this.challengeId = '',
    this.tags = const [],
    required this.createdAt,
    this.isAnnouncement = false,
    this.isSuspended = false,
    this.isDeleted = false,
    this.suspensionReason,
    this.deletionReason,
    this.suspendedAt,
    this.deletedAt,
  });

  factory PostModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return PostModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      caption: data['caption'] ?? '',
      mediaUrl: data['mediaUrl'] ?? '',
      mediaType: data['mediaType'] ?? 'image',
      likeCount: data['likeCount'] ?? 0,
      saveCount: data['saveCount'] ?? 0,
      commentCount: data['commentCount'] ?? 0,
      challengeId: data['challengeId'] ?? '',
      tags: List<String>.from(data['tags'] ?? []),
      createdAt: data['createdAt'] ?? Timestamp.now(),
      isAnnouncement: data['isAnnouncement'] ?? false,
      isSuspended: data['isSuspended'] ?? false,
      isDeleted: data['isDeleted'] ?? false,
      suspensionReason: data['suspensionReason'],
      deletionReason: data['deletionReason'],
      suspendedAt: data['suspendedAt'],
      deletedAt: data['deletedAt'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'caption': caption,
      'mediaUrl': mediaUrl,
      'mediaType': mediaType,
      'likeCount': likeCount,
      'saveCount': saveCount,
      'commentCount': commentCount,
      'challengeId': challengeId,
      'tags': tags,
      'createdAt': createdAt,
      'isAnnouncement': isAnnouncement,
      'isSuspended': isSuspended,
      'isDeleted': isDeleted,
      'suspensionReason': suspensionReason,
      'deletionReason': deletionReason,
      'suspendedAt': suspendedAt,
      'deletedAt': deletedAt,
    };
  }

  bool get isActive => !isSuspended && !isDeleted;
}
