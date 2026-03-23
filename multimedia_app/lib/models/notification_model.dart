import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String? id;
  final String userId;
  final String senderId;
  final String type; // 'like', 'comment', 'system', 'follow'
  final String? postId;
  final String title;
  final String body;
  final Timestamp createdAt;
  final bool isRead;
  final Map<String, dynamic>? data;

  NotificationModel({
    this.id,
    required this.userId,
    required this.senderId,
    required this.type,
    this.postId,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isRead,
    this.data,
  });

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      senderId: data['senderId'] ?? '',
      type: data['type'] ?? '',
      postId: data['postId'],
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      createdAt: data['createdAt'] ?? Timestamp.now(),
      isRead: data['isRead'] ?? false,
      data: data['data'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'senderId': senderId,
      'type': type,
      if (postId != null) 'postId': postId,
      'title': title,
      'body': body,
      'createdAt': createdAt,
      'isRead': isRead,
      if (data != null) 'data': data,
    };
  }

  NotificationModel copyWith({
    String? id,
    String? userId,
    String? senderId,
    String? type,
    String? postId,
    String? title,
    String? body,
    Timestamp? createdAt,
    bool? isRead,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      senderId: senderId ?? this.senderId,
      type: type ?? this.type,
      postId: postId ?? this.postId,
      title: title ?? this.title,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
    );
  }
}
