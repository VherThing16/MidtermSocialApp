import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

class UserCleanupService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Soft delete a user account and handle their posts
  Future<void> deleteUserAccount(String userId) async {
    try {
      // Mark user as deleted
      await _firestore.collection('users').doc(userId).update({
        'isDeleted': true,
        'deletedAt': Timestamp.now(),
        'email': '', // Clear sensitive data
        'username': '[Deleted User]',
      });

      // Soft delete all posts by this user
      QuerySnapshot postsSnapshot = await _firestore
          .collection('posts')
          .where('userId', isEqualTo: userId)
          .get();

      for (DocumentSnapshot postDoc in postsSnapshot.docs) {
        await _firestore.collection('posts').doc(postDoc.id).update({
          'isDeleted': true,
          'deletedAt': Timestamp.now(),
          'deletionReason': 'User account deleted',
        });
      }

      // Handle challenge submissions
      QuerySnapshot submissionsSnapshot = await _firestore
          .collection('challengeSubmissions')
          .where('userId', isEqualTo: userId)
          .get();

      for (DocumentSnapshot submissionDoc in submissionsSnapshot.docs) {
        await _firestore
            .collection('challengeSubmissions')
            .doc(submissionDoc.id)
            .update({'isDeleted': true, 'deletedAt': Timestamp.now()});
      }

      // Handle comments
      QuerySnapshot commentsSnapshot = await _firestore
          .collectionGroup('comments')
          .where('userId', isEqualTo: userId)
          .get();

      for (DocumentSnapshot commentDoc in commentsSnapshot.docs) {
        await commentDoc.reference.update({
          'isDeleted': true,
          'deletedAt': Timestamp.now(),
        });
      }

      // Handle chats (mark as archived)
      QuerySnapshot chatsSnapshot = await _firestore
          .collection('chats')
          .where('participants', arrayContains: userId)
          .get();

      for (DocumentSnapshot chatDoc in chatsSnapshot.docs) {
        await chatDoc.reference.update({
          'isArchived': true,
          'archivedAt': Timestamp.now(),
          'archivedReason': 'User account deleted',
        });
      }
    } catch (e) {
      throw Exception('Error deleting user account: $e');
    }
  }

  /// Check if posts are from deleted users and update them
  Future<void> cleanupPostsFromDeletedUsers() async {
    try {
      // Get all posts
      QuerySnapshot postsSnapshot = await _firestore
          .collection('posts')
          .where('isDeleted', isEqualTo: false)
          .get();

      for (DocumentSnapshot postDoc in postsSnapshot.docs) {
        String userId = postDoc.get('userId') as String;

        // Check if user exists and is not deleted
        DocumentSnapshot userDoc = await _firestore
            .collection('users')
            .doc(userId)
            .get();

        if (!userDoc.exists ||
            (userDoc.data() as Map<String, dynamic>)['isDeleted'] == true) {
          // Mark post as deleted since user doesn't exist or is deleted
          await postDoc.reference.update({
            'isDeleted': true,
            'deletedAt': Timestamp.now(),
            'deletionReason': userDoc.exists
                ? 'User account deleted'
                : 'User not found',
          });
        }
      }
    } catch (e) {
      debugPrint('Error cleaning up posts from deleted users: $e');
    }
  }

  /// Get posts excluding those from deleted users
  Future<List<DocumentSnapshot>> getPostsWithValidUsers() async {
    try {
      // Simple query without complex ordering to avoid index requirement
      QuerySnapshot postsSnapshot = await _firestore
          .collection('posts')
          .where('isDeleted', isEqualTo: false)
          .limit(50) // Limit to avoid index requirement
          .get();

      List<DocumentSnapshot> validPosts = [];

      for (DocumentSnapshot postDoc in postsSnapshot.docs) {
        String userId = postDoc.get('userId') as String;

        // Check if user exists and is not deleted
        DocumentSnapshot userDoc = await _firestore
            .collection('users')
            .doc(userId)
            .get();

        if (userDoc.exists &&
            (userDoc.data() as Map<String, dynamic>)['isDeleted'] != true) {
          validPosts.add(postDoc);
        }
      }

      return validPosts;
    } catch (e) {
      throw Exception('Error getting posts with valid users: $e');
    }
  }

  /// Batch cleanup for maintenance
  Future<void> performMaintenanceCleanup() async {
    try {
      debugPrint('Starting maintenance cleanup for deleted users...');

      await cleanupPostsFromDeletedUsers();

      // Clean up orphaned data
      await _cleanupOrphanedData();

      debugPrint('Maintenance cleanup completed.');
    } catch (e) {
      debugPrint('Error during maintenance cleanup: $e');
    }
  }

  Future<void> _cleanupOrphanedData() async {
    // Clean up likes from deleted users
    QuerySnapshot likesSnapshot = await _firestore
        .collectionGroup('likes')
        .get();

    for (DocumentSnapshot likeDoc in likesSnapshot.docs) {
      String userId = likeDoc.get('userId') as String;

      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get();

      if (!userDoc.exists ||
          (userDoc.data() as Map<String, dynamic>)['isDeleted'] == true) {
        await likeDoc.reference.delete();
      }
    }

    // Clean up saves from deleted users
    QuerySnapshot savesSnapshot = await _firestore
        .collectionGroup('saves')
        .get();

    for (DocumentSnapshot saveDoc in savesSnapshot.docs) {
      String userId = saveDoc.get('userId') as String;

      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get();

      if (!userDoc.exists ||
          (userDoc.data() as Map<String, dynamic>)['isDeleted'] == true) {
        await saveDoc.reference.delete();
      }
    }
  }
}
