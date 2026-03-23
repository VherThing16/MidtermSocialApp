import 'package:cloud_firestore/cloud_firestore.dart';

class CommentModel {
  final String id;
  final String postId;
  final String userId;
  final String username;
  final String userProfileImage;
  final String content;
  final int likeCount;
  final List<String> likedBy;
  final String? parentCommentId; // For replies
  final List<String> replies;
  final Timestamp createdAt;
  final bool isDeleted;
  final bool isModerator;

  CommentModel({
    required this.id,
    required this.postId,
    required this.userId,
    required this.username,
    required this.userProfileImage,
    required this.content,
    this.likeCount = 0,
    this.likedBy = const [],
    this.parentCommentId,
    this.replies = const [],
    required this.createdAt,
    this.isDeleted = false,
    this.isModerator = false,
  });

  factory CommentModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return CommentModel(
      id: doc.id,
      postId: data['postId'] ?? '',
      userId: data['userId'] ?? '',
      username: data['username'] ?? '',
      userProfileImage: data['userProfileImage'] ?? '',
      content: data['content'] ?? '',
      likeCount: data['likeCount'] ?? 0,
      likedBy: List<String>.from(data['likedBy'] ?? []),
      parentCommentId: data['parentCommentId'],
      replies: List<String>.from(data['replies'] ?? []),
      createdAt: data['createdAt'] ?? Timestamp.now(),
      isDeleted: data['isDeleted'] ?? false,
      isModerator: data['isModerator'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'postId': postId,
      'userId': userId,
      'username': username,
      'userProfileImage': userProfileImage,
      'content': content,
      'likeCount': likeCount,
      'likedBy': likedBy,
      'parentCommentId': parentCommentId,
      'replies': replies,
      'createdAt': createdAt,
      'isDeleted': isDeleted,
      'isModerator': isModerator,
    };
  }

  CommentModel copyWith({
    String? content,
    int? likeCount,
    List<String>? likedBy,
    List<String>? replies,
    bool? isDeleted,
  }) {
    return CommentModel(
      id: id,
      postId: postId,
      userId: userId,
      username: username,
      userProfileImage: userProfileImage,
      content: content ?? this.content,
      likeCount: likeCount ?? this.likeCount,
      likedBy: likedBy ?? this.likedBy,
      parentCommentId: parentCommentId,
      replies: replies ?? this.replies,
      createdAt: createdAt,
      isDeleted: isDeleted ?? this.isDeleted,
      isModerator: isModerator,
    );
  }
}
