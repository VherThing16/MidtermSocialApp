import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../core/constants.dart';
import '../models/user_model.dart';
import 'notification_service.dart';
import 'firestore_service.dart';

class FollowService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final NotificationService _notificationService = NotificationService();
  final FirestoreService _firestoreService = FirestoreService();

  Future<void> followUser(String currentUserId, String targetUserId) async {
    if (currentUserId == targetUserId) {
      throw Exception('Cannot follow yourself');
    }

    debugPrint('Following user: $targetUserId by: $currentUserId');

    try {
      // Get user data to check moderator status
      DocumentSnapshot currentUserDoc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(currentUserId)
          .get();

      DocumentSnapshot targetUserDoc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(targetUserId)
          .get();

      if (!currentUserDoc.exists || !targetUserDoc.exists) {
        throw Exception('User not found');
      }

      UserModel currentUser = UserModel.fromFirestore(currentUserDoc);
      UserModel targetUser = UserModel.fromFirestore(targetUserDoc);

      // Check moderator restrictions
      if (currentUser.isModerator) {
        throw Exception('Moderators cannot follow users');
      }

      if (targetUser.isModerator) {
        throw Exception('Cannot follow moderator accounts');
      }

      // Get batch write for atomic operations
      WriteBatch batch = _firestore.batch();

      // Update current user's following list
      DocumentReference currentUserRef = _firestore
          .collection(AppConstants.usersCollection)
          .doc(currentUserId);
      batch.update(currentUserRef, {
        'following': FieldValue.arrayUnion([targetUserId]),
      });

      // Update target user's followers list
      DocumentReference targetUserRef = _firestore
          .collection(AppConstants.usersCollection)
          .doc(targetUserId);
      batch.update(targetUserRef, {
        'followers': FieldValue.arrayUnion([currentUserId]),
      });

      // Commit batch
      await batch.commit();

      debugPrint('Batch update completed successfully');

      // Create follow notification
      try {
        await _notificationService.createNotification(
          userId: targetUserId,
          senderId: currentUserId,
          type: 'follow',
          postId: null,
          title: 'Someone started following you',
          body: 'Tap to see their profile',
        );
        debugPrint('Follow notification created successfully');
      } catch (notificationError) {
        debugPrint(
          'Warning: Failed to create follow notification: $notificationError',
        );
        // Don't fail the follow operation if notification fails
      }

      debugPrint('Successfully followed user: $targetUserId');
    } catch (e) {
      debugPrint('Error following user: $e');
      rethrow;
    }
  }

  Future<void> unfollowUser(String currentUserId, String targetUserId) async {
    if (currentUserId == targetUserId) {
      throw Exception('Cannot unfollow yourself');
    }

    debugPrint('Unfollowing user: $targetUserId by: $currentUserId');

    try {
      // Get batch write for atomic operations
      WriteBatch batch = _firestore.batch();

      // Update current user's following list
      DocumentReference currentUserRef = _firestore
          .collection(AppConstants.usersCollection)
          .doc(currentUserId);
      batch.update(currentUserRef, {
        'following': FieldValue.arrayRemove([targetUserId]),
      });

      // Update target user's followers list
      DocumentReference targetUserRef = _firestore
          .collection(AppConstants.usersCollection)
          .doc(targetUserId);
      batch.update(targetUserRef, {
        'followers': FieldValue.arrayRemove([currentUserId]),
      });

      // Commit batch
      await batch.commit();

      debugPrint('Successfully unfollowed user: $targetUserId');
    } catch (e) {
      debugPrint('Error unfollowing user: $e');
      rethrow;
    }
  }

  Future<bool> isFollowing(String currentUserId, String targetUserId) async {
    try {
      DocumentSnapshot userDoc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(currentUserId)
          .get();

      if (!userDoc.exists) return false;

      UserModel user = UserModel.fromFirestore(userDoc);
      return user.following.contains(targetUserId);
    } catch (e) {
      debugPrint('Error checking follow status: $e');
      return false;
    }
  }

  Future<List<UserModel>> getFollowers(String userId) async {
    try {
      DocumentSnapshot userDoc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .get();

      if (!userDoc.exists) return [];

      UserModel user = UserModel.fromFirestore(userDoc);
      List<UserModel> followers = [];

      for (String followerId in user.followers) {
        UserModel? follower = await _firestoreService.getUserData(followerId);
        if (follower != null) {
          followers.add(follower);
        }
      }

      return followers;
    } catch (e) {
      debugPrint('Error fetching followers: $e');
      return [];
    }
  }

  Future<List<UserModel>> getFollowing(String userId) async {
    try {
      DocumentSnapshot userDoc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .get();

      if (!userDoc.exists) return [];

      UserModel user = UserModel.fromFirestore(userDoc);
      List<UserModel> following = [];

      for (String followingId in user.following) {
        UserModel? followingUser = await _firestoreService.getUserData(
          followingId,
        );
        if (followingUser != null) {
          following.add(followingUser);
        }
      }

      return following;
    } catch (e) {
      debugPrint('Error fetching following: $e');
      return [];
    }
  }

  Future<int> getFollowersCount(String userId) async {
    try {
      DocumentSnapshot userDoc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .get();

      if (!userDoc.exists) return 0;

      UserModel user = UserModel.fromFirestore(userDoc);
      return user.followers.length;
    } catch (e) {
      debugPrint('Error fetching followers count: $e');
      return 0;
    }
  }

  Future<int> getFollowingCount(String userId) async {
    try {
      DocumentSnapshot userDoc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .get();

      if (!userDoc.exists) return 0;

      UserModel user = UserModel.fromFirestore(userDoc);
      return user.following.length;
    } catch (e) {
      debugPrint('Error fetching following count: $e');
      return 0;
    }
  }

  Future<String> createOrGetChat(
    String currentUserId,
    String targetUserId, {
    bool fromProfile = false,
  }) async {
    if (currentUserId == targetUserId) {
      return ''; // Cannot chat with yourself
    }

    try {
      // Check if chat already exists between these users
      // We need to query differently since we can't use array-contains twice
      QuerySnapshot existingChat = await _firestore
          .collection(AppConstants.chatsCollection)
          .where('participants', arrayContains: currentUserId)
          .get();

      // Create sorted participants list for comparison
      List<String> targetParticipants = [currentUserId, targetUserId];
      targetParticipants.sort();

      // Filter results to find chat with both participants
      for (var doc in existingChat.docs) {
        List<dynamic> participants = List<dynamic>.from(
          doc.get('participants'),
        );
        participants.sort(); // Sort for consistent comparison

        if (participants.length == targetParticipants.length &&
            participants[0] == targetParticipants[0] &&
            participants[1] == targetParticipants[1]) {
          return doc.id; // Found existing chat
        }
      }

      // Create new chat if none found
      List<String> participants = [currentUserId, targetUserId];
      participants.sort(); // Sort to match ChatProvider's format

      DocumentReference chatRef = await _firestore
          .collection(AppConstants.chatsCollection)
          .add({
            'participants': participants,
            'createdAt': Timestamp.now(),
            'lastMessage': '',
            'lastMessageAt': Timestamp.now(),
          });

      String chatId = chatRef.id;

      // If initiated from profile, send initial message to notify target user
      if (fromProfile) {
        await _firestore
            .collection(AppConstants.chatsCollection)
            .doc(chatId)
            .collection(AppConstants.messagesCollection)
            .add({
              'chatId': chatId,
              'senderId': currentUserId,
              'content': '👋 Started a conversation with you!',
              'messageType': 'text',
              'createdAt': Timestamp.now(),
            });
      }

      return chatId;
    } catch (e) {
      debugPrint('Error creating/getting chat: $e');
      return '';
    }
  }
}
