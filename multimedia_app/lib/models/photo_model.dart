import 'package:cloud_firestore/cloud_firestore.dart';

class PhotoModel {
  final String id;
  final String userId;
  final String caption;
  final String imageUrl;
  final int likeCount;
  final int saveCount;
  final String challengeId;
  final List<String> tags;
  final Timestamp createdAt;
  final Timestamp? updatedAt;
  final bool isActive;

  PhotoModel({
    required this.id,
    required this.userId,
    required this.caption,
    required this.imageUrl,
    this.likeCount = 0,
    this.saveCount = 0,
    this.challengeId = '',
    this.tags = const [],
    required this.createdAt,
    this.updatedAt,
    this.isActive = true,
  });

  factory PhotoModel.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return PhotoModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      caption: data['caption'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      likeCount: data['likeCount'] ?? 0,
      saveCount: data['saveCount'] ?? 0,
      challengeId: data['challengeId'] ?? '',
      tags: List<String>.from(data['tags'] ?? []),
      createdAt: data['createdAt'] ?? Timestamp.now(),
      updatedAt: data['updatedAt'],
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'caption': caption,
      'imageUrl': imageUrl,
      'likeCount': likeCount,
      'saveCount': saveCount,
      'challengeId': challengeId,
      'tags': tags,
      'createdAt': createdAt,
      'updatedAt': FieldValue.serverTimestamp(),
      'isActive': isActive,
    };
  }

  PhotoModel copyWith({
    String? id,
    String? userId,
    String? caption,
    String? imageUrl,
    int? likeCount,
    int? saveCount,
    String? challengeId,
    List<String>? tags,
    Timestamp? createdAt,
    Timestamp? updatedAt,
    bool? isActive,
  }) {
    return PhotoModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      caption: caption ?? this.caption,
      imageUrl: imageUrl ?? this.imageUrl,
      likeCount: likeCount ?? this.likeCount,
      saveCount: saveCount ?? this.saveCount,
      challengeId: challengeId ?? this.challengeId,
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
    );
  }
}
