import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import '../core/constants.dart';
import '../core/level_definitions.dart';
import '../models/user_model.dart';
import '../models/post_model.dart';
import 'user_cleanup_service.dart';
import 'points_service.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final PointsService _pointsService = PointsService();

  // User Operations
  Future<void> createUserData(UserModel user) async {
    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(user.uid)
        .set(user.toMap());
  }

  Future<UserModel?> getUserData(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .get();

      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      throw Exception('Error fetching user data: $e');
    }
  }

  Future<void> updateUserData(UserModel user) async {
    debugPrint('FirestoreService.updateUserData called for user: ${user.uid}');
    debugPrint('User data to update: ${user.toMap()}');

    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(user.uid)
          .update(user.toMap());
      debugPrint(
        'Firestore update completed successfully for user: ${user.uid}',
      );
    } catch (e) {
      debugPrint('Error in Firestore update: $e');
      rethrow;
    }
  }

  // Post Operations
  Future<String> createPost(PostModel post) async {
    DocumentReference docRef = await _firestore
        .collection(AppConstants.postsCollection)
        .add(post.toMap());

    // Award points for post creation
    await _pointsService.awardPostCreationPoints(post.userId);

    return docRef.id;
  }

  Future<List<DocumentSnapshot>> getPosts({int limit = 20}) async {
    final cleanupService = UserCleanupService();

    try {
      // Get posts with valid users only
      List<DocumentSnapshot> validPosts = await cleanupService
          .getPostsWithValidUsers();

      // Apply limit
      if (validPosts.length > limit) {
        validPosts = validPosts.take(limit).toList();
      }

      return validPosts;
    } catch (e) {
      // Fallback to regular query if cleanup fails
      debugPrint('Cleanup service failed, using fallback: $e');
      QuerySnapshot snapshot = await _firestore
          .collection(AppConstants.postsCollection)
          .where('isDeleted', isEqualTo: false)
          .where('isSuspended', isEqualTo: false)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs;
    }
  }

  Future<List<DocumentSnapshot>> getFeedPosts({int limit = 20}) async {
    QuerySnapshot snapshot = await _firestore
        .collection(AppConstants.postsCollection)
        .where('isDeleted', isEqualTo: false)
        .where('isSuspended', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs;
  }

  Future<List<DocumentSnapshot>> getUserPosts(
    String userId, {
    int limit = 20,
  }) async {
    QuerySnapshot snapshot = await _firestore
        .collection(AppConstants.postsCollection)
        .where('userId', isEqualTo: userId)
        .where('isDeleted', isEqualTo: false)
        .where('isSuspended', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs;
  }

  Future<DocumentSnapshot> getPostById(String postId) async {
    return await _firestore
        .collection(AppConstants.postsCollection)
        .doc(postId)
        .get();
  }

  Future<void> toggleLike(String postId) async {
    String? userId = _auth.currentUser?.uid;
    if (userId == null) return;

    await _firestore
        .collection(AppConstants.postsCollection)
        .doc(postId)
        .update({'likeCount': FieldValue.increment(1)});

    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .update({'points': FieldValue.increment(AppConstants.pointsPerLike)});
  }

  Future<void> likePost(String postId) async {
    String? userId = _auth.currentUser?.uid;
    if (userId == null) return;

    // Get post owner info
    DocumentSnapshot postDoc = await _firestore
        .collection(AppConstants.postsCollection)
        .doc(postId)
        .get();

    if (!postDoc.exists) return;

    String postOwnerId = postDoc.get('userId');

    // Check if liker is constellation
    DocumentSnapshot likerDoc = await _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .get();

    bool isConstellation = false;
    if (likerDoc.exists) {
      int likerPoints = likerDoc.get('points') ?? 0;
      int likerLevel = LevelDefinitions.getUserLevel(likerPoints);
      isConstellation = LevelDefinitions.isConstellationLevel(likerLevel);
    }

    // Create a like document to track this user's like
    await _firestore.collection('likes').doc('${userId}_$postId').set({
      'userId': userId,
      'postId': postId,
      'likedAt': Timestamp.now(),
    });

    // Increment post like count
    await _firestore
        .collection(AppConstants.postsCollection)
        .doc(postId)
        .update({'likeCount': FieldValue.increment(1)});

    // Award points to post owner
    await _pointsService.awardLikePoints(postOwnerId, userId, isConstellation);
  }

  Future<void> unlikePost(String postId) async {
    String? userId = _auth.currentUser?.uid;
    if (userId == null) return;

    // Remove like document
    await _firestore.collection('likes').doc('${userId}_$postId').delete();

    // Decrement post like count
    await _firestore
        .collection(AppConstants.postsCollection)
        .doc(postId)
        .update({'likeCount': FieldValue.increment(-1)});
  }

  Future<bool> isPostLikedByUser(String userId, String postId) async {
    try {
      DocumentSnapshot likeDoc = await _firestore
          .collection('likes')
          .doc('${userId}_$postId')
          .get();

      return likeDoc.exists;
    } catch (e) {
      debugPrint('Error checking like status: $e');
      return false;
    }
  }

  Future<void> savePost(String userId, String postId) async {
    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.savedPostsCollection)
        .doc(postId)
        .set({'postId': postId, 'savedAt': Timestamp.now()});

    await _firestore
        .collection(AppConstants.postsCollection)
        .doc(postId)
        .update({'saveCount': FieldValue.increment(1)});

    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .update({'points': FieldValue.increment(AppConstants.pointsPerSave)});
  }

  Future<void> unsavePost(String userId, String postId) async {
    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.savedPostsCollection)
        .doc(postId)
        .delete();

    await _firestore
        .collection(AppConstants.postsCollection)
        .doc(postId)
        .update({'saveCount': FieldValue.increment(-1)});
  }

  Future<List<DocumentSnapshot>> getSavedPosts(String userId) async {
    QuerySnapshot snapshot = await _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.savedPostsCollection)
        .orderBy('savedAt', descending: true)
        .get();

    return snapshot.docs;
  }

  Future<void> clearSavedPosts(String userId) async {
    QuerySnapshot snapshot = await _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.savedPostsCollection)
        .get();

    for (DocumentSnapshot doc in snapshot.docs) {
      await doc.reference.delete();
    }
  }

  // Challenge Operations
  Future<List<DocumentSnapshot>> getChallenges() async {
    QuerySnapshot snapshot = await _firestore
        .collection(AppConstants.challengesCollection)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs;
  }

  Future<List<DocumentSnapshot>> getPendingSubmissions() async {
    QuerySnapshot snapshot = await _firestore
        .collection(AppConstants.challengeSubmissionsCollection)
        .where('status', isEqualTo: AppConstants.pendingStatus)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs;
  }

  Future<void> deletePost(String postId) async {
    String? userId = _auth.currentUser?.uid;
    if (userId == null) return;

    // Get post data before deleting for image cleanup
    String? mediaUrl;
    try {
      DocumentSnapshot<Map<String, dynamic>> postSnapshot = await _firestore
          .collection(AppConstants.postsCollection)
          .doc(postId)
          .get();

      if (postSnapshot.exists) {
        Map<String, dynamic> postData = postSnapshot.data()!;
        mediaUrl = postData['mediaUrl'] as String?;
      }
    } catch (e) {
      debugPrint('Error getting post data before deletion: $e');
    }

    // Soft delete: Mark post as deleted instead of removing document
    await _firestore
        .collection(AppConstants.postsCollection)
        .doc(postId)
        .update({
          'isDeleted': true,
          'deletedAt': Timestamp.now(),
          'deletionReason': 'Deleted by user',
        });

    // Also remove from all users' saved posts collections
    try {
      QuerySnapshot savedReferencesSnapshot = await _firestore
          .collectionGroup('savedPosts')
          .where('postId', isEqualTo: postId)
          .get();

      for (DocumentSnapshot doc in savedReferencesSnapshot.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      debugPrint('Error removing post from saved collections: $e');
    }

    // Delete associated image from storage if it exists
    if (mediaUrl != null && mediaUrl.isNotEmpty) {
      try {
        await FirebaseStorage.instance.refFromURL(mediaUrl).delete();
      } catch (e) {
        // Log error but don't fail the delete operation
        debugPrint('Error deleting post image: $e');
      }
    }
  }

  // Chat Operations
  Future<List<DocumentSnapshot>> getChats(String userId) async {
    QuerySnapshot snapshot = await _firestore
        .collection(AppConstants.chatsCollection)
        .where('participants', arrayContains: userId)
        .orderBy('lastUpdated', descending: true)
        .get();

    return snapshot.docs;
  }

  Stream<QuerySnapshot> getMessagesStream(String chatId) {
    return _firestore
        .collection(AppConstants.chatsCollection)
        .doc(chatId)
        .collection(AppConstants.messagesCollection)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Comment Operations
  Future<String> createComment({
    required String postId,
    required String userId,
    required String username,
    required String userProfileImage,
    required String content,
    String? parentCommentId,
    bool isModerator = false,
  }) async {
    DocumentReference docRef = await _firestore.collection('comments').add({
      'postId': postId,
      'userId': userId,
      'username': username,
      'userProfileImage': userProfileImage,
      'content': content,
      'likeCount': 0,
      'likedBy': [],
      'parentCommentId': parentCommentId,
      'replies': [],
      'createdAt': Timestamp.now(),
      'isDeleted': false,
      'isModerator': isModerator,
    });

    // If this is a reply, add it to parent comment's replies
    if (parentCommentId != null) {
      await _firestore.collection('comments').doc(parentCommentId).update({
        'replies': FieldValue.arrayUnion([docRef.id]),
      });
    } else {
      // Only increment post comment count for top-level comments
      await _firestore
          .collection(AppConstants.postsCollection)
          .doc(postId)
          .update({'commentCount': FieldValue.increment(1)});
    }

    return docRef.id;
  }

  Future<List<DocumentSnapshot>> getComments(
    String postId, {
    int limit = 20,
  }) async {
    QuerySnapshot snapshot = await _firestore
        .collection('comments')
        .where('postId', isEqualTo: postId)
        .where('parentCommentId', isNull: true)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs;
  }

  Future<List<DocumentSnapshot>> getReplies(String parentCommentId) async {
    QuerySnapshot snapshot = await _firestore
        .collection('comments')
        .where('parentCommentId', isEqualTo: parentCommentId)
        .orderBy('createdAt')
        .get();

    return snapshot.docs;
  }

  Future<void> likeComment(String commentId, String userId) async {
    // Add to comment likes
    await _firestore
        .collection('comment_likes')
        .doc('${userId}_$commentId')
        .set({
          'userId': userId,
          'commentId': commentId,
          'likedAt': Timestamp.now(),
        });

    // Update comment like count and likedBy array
    await _firestore.collection('comments').doc(commentId).update({
      'likeCount': FieldValue.increment(1),
      'likedBy': FieldValue.arrayUnion([userId]),
    });
  }

  Future<void> unlikeComment(String commentId, String userId) async {
    // Remove from comment likes
    await _firestore
        .collection('comment_likes')
        .doc('${userId}_$commentId')
        .delete();

    // Update comment like count and likedBy array
    await _firestore.collection('comments').doc(commentId).update({
      'likeCount': FieldValue.increment(-1),
      'likedBy': FieldValue.arrayRemove([userId]),
    });
  }

  Future<bool> isCommentLikedByUser(String userId, String commentId) async {
    DocumentSnapshot likeDoc = await _firestore
        .collection('comment_likes')
        .doc('${userId}_$commentId')
        .get();

    return likeDoc.exists;
  }

  Future<void> deleteComment(String commentId) async {
    await _firestore.collection('comments').doc(commentId).update({
      'isDeleted': true,
      'content': '[This comment has been deleted]',
    });
  }

  Future<void> deleteCommentByModerator(String commentId) async {
    // Get the comment to check if it's a reply
    DocumentSnapshot commentDoc = await _firestore
        .collection('comments')
        .doc(commentId)
        .get();

    if (commentDoc.exists) {
      Map<String, dynamic> commentData =
          commentDoc.data() as Map<String, dynamic>;
      String? parentCommentId = commentData['parentCommentId'];

      String deleteMessage = parentCommentId != null
          ? '[This reply was deleted by a moderator]'
          : '[This comment was deleted by a moderator]';

      await _firestore.collection('comments').doc(commentId).update({
        'isDeleted': true,
        'content': deleteMessage,
      });
    }
  }

  Future<void> reportUser({
    required String reporterId,
    required String reportedUserId,
    required String reason,
    String? details,
  }) async {
    await _firestore.collection('reports').add({
      'reporterId': reporterId,
      'reportedUserId': reportedUserId,
      'reason': reason,
      'details': details,
      'createdAt': Timestamp.now(),
      'status': 'pending',
    });
  }

  Future<void> blockUser(String blockerId, String blockedUserId) async {
    await _firestore
        .collection('blocked_users')
        .doc('${blockerId}_$blockedUserId')
        .set({
          'blockerId': blockerId,
          'blockedUserId': blockedUserId,
          'blockedAt': Timestamp.now(),
        });
  }

  Future<void> unblockUser(String blockerId, String blockedUserId) async {
    await _firestore
        .collection('blocked_users')
        .doc('${blockerId}_$blockedUserId')
        .delete();
  }

  Future<bool> isUserBlocked(String blockerId, String blockedUserId) async {
    DocumentSnapshot blockDoc = await _firestore
        .collection('blocked_users')
        .doc('${blockerId}_$blockedUserId')
        .get();

    return blockDoc.exists;
  }

  Future<List<DocumentSnapshot>> getBlockedUsers(String userId) async {
    QuerySnapshot snapshot = await _firestore
        .collection('blocked_users')
        .where('blockerId', isEqualTo: userId)
        .get();

    return snapshot.docs;
  }
}
