import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../core/constants.dart';
import '../models/notification_model.dart';
import '../models/user_model.dart';
import 'firestore_service.dart';

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirestoreService _firestoreService = FirestoreService();

  Future<void> createNotification({
    required String userId,
    required String senderId,
    required String type,
    String? postId,
    required String title,
    required String body,
  }) async {
    // Don't create notification if user is notifying themselves
    if (senderId == userId) {
      debugPrint(
        'Skipping self-notification: senderId=$senderId, userId=$userId',
      );
      return;
    }

    final notification = NotificationModel(
      userId: userId,
      senderId: senderId,
      type: type,
      postId: postId,
      title: title,
      body: body,
      createdAt: Timestamp.now(),
      isRead: false,
    );

    try {
      debugPrint(
        'Creating notification: userId=$userId, senderId=$senderId, type=$type',
      );
      await _firestore
          .collection(AppConstants.notificationsCollection)
          .add(notification.toFirestore());
      debugPrint('Notification created successfully');
    } catch (e) {
      debugPrint('Error creating notification: $e');
      debugPrint('Notification data: ${notification.toFirestore()}');
      rethrow;
    }
  }

  Future<void> createLikeNotification(String postId, String likerId) async {
    try {
      // Get the post owner
      DocumentSnapshot postDoc = await _firestore
          .collection(AppConstants.postsCollection)
          .doc(postId)
          .get();

      if (!postDoc.exists) return;

      String postOwnerId = postDoc.get('userId');

      // Get liker user details
      DocumentSnapshot likerDoc = await _firestore
          .collection('users')
          .doc(likerId)
          .get();

      if (!likerDoc.exists) return;

      Map<String, dynamic> likerData = likerDoc.data() as Map<String, dynamic>;
      String likerUsername = likerData['username'] ?? 'Unknown';
      bool likerIsModerator = likerData['isModerator'] ?? false;
      bool likerIsVerifiedCreator = likerData['isVerifiedCreator'] ?? false;

      // Get post owner details to check relationship
      DocumentSnapshot postOwnerDoc = await _firestore
          .collection('users')
          .doc(postOwnerId)
          .get();

      if (!postOwnerDoc.exists) return;

      Map<String, dynamic> postOwnerData =
          postOwnerDoc.data() as Map<String, dynamic>;
      List<String> postOwnerFollowing = List<String>.from(
        postOwnerData['following'] ?? [],
      );
      List<String> postOwnerFollowers = List<String>.from(
        postOwnerData['followers'] ?? [],
      );

      // Determine relationship and role
      bool isMutual =
          postOwnerFollowing.contains(likerId) &&
          postOwnerFollowers.contains(likerId);
      String likerRole = likerIsModerator
          ? 'sponsor'
          : likerIsVerifiedCreator
          ? 'constellation'
          : 'incarnation';

      // Create notification title based on relationship and role
      String notificationTitle;
      if (isMutual) {
        notificationTitle = '$likerRole $likerUsername liked your post';
      } else {
        notificationTitle = '$likerRole $likerUsername liked your post';
      }

      await createNotification(
        userId: postOwnerId,
        senderId: likerId,
        type: 'like',
        postId: postId,
        title: notificationTitle,
        body: 'Tap to see the post',
      );
    } catch (e) {
      debugPrint('Error creating like notification: $e');
    }
  }

  Future<void> createCommentNotification(
    String postId,
    String commenterId,
  ) async {
    try {
      // Get the post owner
      DocumentSnapshot postDoc = await _firestore
          .collection(AppConstants.postsCollection)
          .doc(postId)
          .get();

      if (!postDoc.exists) {
        debugPrint('Post not found: $postId');
        return;
      }

      String postOwnerId = postDoc.get('userId');

      // Get commenter user details
      DocumentSnapshot commenterDoc = await _firestore
          .collection('users')
          .doc(commenterId)
          .get();

      if (!commenterDoc.exists) return;

      Map<String, dynamic> commenterData =
          commenterDoc.data() as Map<String, dynamic>;
      String commenterUsername = commenterData['username'] ?? 'Unknown';

      // Don't notify if commenting on your own post
      if (commenterId == postOwnerId) {
        debugPrint('User commenting on own post, skipping notification');
        return;
      }

      await createNotification(
        userId: postOwnerId,
        senderId: commenterId,
        type: 'comment',
        postId: postId,
        title: '$commenterUsername commented on your post',
        body: 'Tap to see the comment',
      );
      debugPrint('Comment notification created successfully');
    } catch (e) {
      debugPrint('Error creating comment notification: $e');
      debugPrint('Stack trace: ${StackTrace.current}');
    }
  }

  Future<void> createReplyNotification(
    String postId,
    String commenterId,
    String parentCommentId,
  ) async {
    try {
      // Get parent comment
      DocumentSnapshot commentDoc = await _firestore
          .collection('comments')
          .doc(parentCommentId)
          .get();

      if (!commentDoc.exists) return;

      String parentCommentOwnerId = commentDoc.get('userId');

      // Get replier user details
      DocumentSnapshot commenterDoc = await _firestore
          .collection('users')
          .doc(commenterId)
          .get();

      if (!commenterDoc.exists) return;

      Map<String, dynamic> commenterData =
          commenterDoc.data() as Map<String, dynamic>;
      String commenterUsername = commenterData['username'] ?? 'Unknown';

      // Don't notify if replying to your own comment
      if (commenterId == parentCommentOwnerId) return;

      await createNotification(
        userId: parentCommentOwnerId,
        senderId: commenterId,
        type: 'reply',
        postId: postId,
        title: '$commenterUsername replied to your comment',
        body: 'Tap to see the reply',
      );
    } catch (e) {
      debugPrint('Error creating reply notification: $e');
    }
  }

  Future<void> createSaveNotification(String postId, String saverId) async {
    try {
      // Get the post owner
      DocumentSnapshot postDoc = await _firestore
          .collection(AppConstants.postsCollection)
          .doc(postId)
          .get();

      if (!postDoc.exists) return;

      String postOwnerId = postDoc.get('userId');

      // Get saver user details
      DocumentSnapshot saverDoc = await _firestore
          .collection('users')
          .doc(saverId)
          .get();

      if (!saverDoc.exists) return;

      Map<String, dynamic> saverData = saverDoc.data() as Map<String, dynamic>;
      String saverUsername = saverData['username'] ?? 'Unknown';
      bool saverIsModerator = saverData['isModerator'] ?? false;
      bool saverIsVerifiedCreator = saverData['isVerifiedCreator'] ?? false;

      // Get post owner details to check relationship
      DocumentSnapshot postOwnerDoc = await _firestore
          .collection('users')
          .doc(postOwnerId)
          .get();

      if (!postOwnerDoc.exists) return;

      Map<String, dynamic> postOwnerData =
          postOwnerDoc.data() as Map<String, dynamic>;
      List<String> postOwnerFollowing = List<String>.from(
        postOwnerData['following'] ?? [],
      );
      List<String> postOwnerFollowers = List<String>.from(
        postOwnerData['followers'] ?? [],
      );

      // Determine relationship and role
      bool isMutual =
          postOwnerFollowing.contains(saverId) &&
          postOwnerFollowers.contains(saverId);
      String saverRole = saverIsModerator
          ? 'sponsor'
          : saverIsVerifiedCreator
          ? 'constellation'
          : 'incarnation';

      // Create notification title based on relationship and role
      String notificationTitle;
      if (isMutual) {
        notificationTitle = '$saverRole $saverUsername saved your post';
      } else {
        notificationTitle = '$saverRole $saverUsername saved your post';
      }

      await createNotification(
        userId: postOwnerId,
        senderId: saverId,
        type: 'save',
        postId: postId,
        title: notificationTitle,
        body: 'Tap to see the post',
      );
    } catch (e) {
      debugPrint('Error creating save notification: $e');
    }
  }

  Future<void> createFollowNotification(
    String followerId,
    String followingId,
  ) async {
    try {
      // Get follower user details
      DocumentSnapshot followerDoc = await _firestore
          .collection('users')
          .doc(followerId)
          .get();

      if (!followerDoc.exists) return;

      Map<String, dynamic> followerData =
          followerDoc.data() as Map<String, dynamic>;
      String followerUsername = followerData['username'] ?? 'Unknown';
      bool followerIsModerator = followerData['isModerator'] ?? false;
      bool followerIsVerifiedCreator =
          followerData['isVerifiedCreator'] ?? false;

      // Get following user details
      DocumentSnapshot followingDoc = await _firestore
          .collection('users')
          .doc(followingId)
          .get();

      if (!followingDoc.exists) return;

      // Determine follower role
      String followerRole = followerIsModerator
          ? 'sponsor'
          : followerIsVerifiedCreator
          ? 'constellation'
          : 'incarnation';

      // Create follow notification
      await createNotification(
        userId: followingId,
        senderId: followerId,
        type: 'follow',
        postId: null, // Not related to a specific post
        title: '$followerRole $followerUsername started following you',
        body: 'Tap to view their profile',
      );
    } catch (e) {
      debugPrint('Error creating follow notification: $e');
    }
  }

  Future<void> createChallengeNotification(
    String challengeId,
    String participantId,
  ) async {
    try {
      // Get challenge details
      DocumentSnapshot challengeDoc = await _firestore
          .collection(AppConstants.challengesCollection)
          .doc(challengeId)
          .get();

      if (!challengeDoc.exists) return;

      String challengeTitle = challengeDoc.get('title');

      // Get participant's user data
      UserModel? participant = await _firestoreService.getUserData(
        participantId,
      );
      if (participant == null) return;

      // Notify moderators about new challenge submissions
      QuerySnapshot moderatorDocs = await _firestore
          .collection(AppConstants.usersCollection)
          .where('isModerator', isEqualTo: true)
          .get();

      for (DocumentSnapshot moderatorDoc in moderatorDocs.docs) {
        String moderatorId = moderatorDoc.id;

        await createNotification(
          userId: moderatorId,
          senderId: participantId,
          type: 'challenge_submission',
          postId: null, // Not related to a post
          title: '${participant.username} submitted to challenge',
          body: 'Challenge: $challengeTitle',
        );
      }
    } catch (e) {
      debugPrint('Error creating challenge notification: $e');
    }
  }

  Future<void> markAsRead(String notificationId) async {
    await _firestore
        .collection(AppConstants.notificationsCollection)
        .doc(notificationId)
        .update({'isRead': true});
  }

  Future<void> markAllAsRead(String userId) async {
    final unreadNotifications = await _firestore
        .collection(AppConstants.notificationsCollection)
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();

    if (unreadNotifications.docs.isEmpty) return;

    final batch = _firestore.batch();
    for (final doc in unreadNotifications.docs) {
      batch.update(doc.reference, {'isRead': true});
    }

    await batch.commit();
  }

  Stream<QuerySnapshot> getUserNotificationsStream(String userId) {
    return _firestore
        .collection(AppConstants.notificationsCollection)
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<int> getUnreadCount(String userId) async {
    final snapshot = await _firestore
        .collection(AppConstants.notificationsCollection)
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();

    return snapshot.docs.length;
  }
}
