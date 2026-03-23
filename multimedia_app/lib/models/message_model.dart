import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MessageModel {
  final String id;
  final String chatId;
  final String senderId;
  final String content;
  final String messageType;
  final Timestamp createdAt;
  final bool isAutomated;

  MessageModel({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.content,
    required this.messageType,
    required this.createdAt,
    this.isAutomated = false,
  });

  factory MessageModel.fromFirestore(
    DocumentSnapshot doc, [
    Map<String, dynamic>? data,
  ]) {
    data ??= doc.data() as Map<String, dynamic>;
    debugPrint('Parsing message: ${doc.id}, data: $data');

    try {
      return MessageModel(
        id: doc.id,
        chatId: data['chatId']?.toString() ?? '',
        senderId: data['senderId']?.toString() ?? '',
        content: data['content']?.toString() ?? '',
        messageType: data['messageType']?.toString() ?? 'text',
        createdAt: data['createdAt'] ?? Timestamp.now(),
        isAutomated: data['isAutomated'] ?? false,
      );
    } catch (e) {
      debugPrint('Error parsing message: $e');
      return MessageModel(
        id: doc.id,
        chatId: data['chatId']?.toString() ?? '',
        senderId: data['senderId']?.toString() ?? '',
        content: '[Error loading message]',
        messageType: 'text',
        createdAt: Timestamp.now(),
        isAutomated: false,
      );
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'chatId': chatId,
      'senderId': senderId,
      'content': content,
      'messageType': messageType,
      'createdAt': createdAt,
      'isAutomated': isAutomated,
    };
  }
}

class ChallengeSubmission {
  final String id;
  final String challengeId;
  final String postId;
  final String userId;
  final String status;
  final Timestamp createdAt;

  ChallengeSubmission({
    required this.id,
    required this.challengeId,
    required this.postId,
    required this.userId,
    required this.status,
    required this.createdAt,
  });

  factory ChallengeSubmission.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return ChallengeSubmission(
      id: doc.id,
      challengeId: data['challengeId'] ?? '',
      postId: data['postId'] ?? '',
      userId: data['userId'] ?? '',
      status: data['status'] ?? 'Pending',
      createdAt: data['createdAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'challengeId': challengeId,
      'postId': postId,
      'userId': userId,
      'status': status,
      'createdAt': createdAt,
    };
  }

  ChallengeSubmission copyWith({String? id, String? status}) {
    return ChallengeSubmission(
      id: id ?? this.id,
      challengeId: challengeId,
      postId: postId,
      userId: userId,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}
