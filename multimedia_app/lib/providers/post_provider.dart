import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firestore_service.dart';
import '../models/post_model.dart';
import '../models/notification_model.dart';
import '../core/constants.dart';

class PostProvider with ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<PostModel> _posts = [];
  final Set<String> _savedPostIds = {};
  bool _isLoading = false;
  String? _errorMessage;

  List<PostModel> get posts => _posts;
  List<PostModel> get activePosts =>
      _posts.where((post) => post.isActive).toList();
  Set<String> get savedPostIds => _savedPostIds;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool isSaved(String postId) {
    return _savedPostIds.contains(postId);
  }

  Future<void> fetchPosts() async {
    _setLoading(true);
    _errorMessage = null;

    try {
      List<DocumentSnapshot> docs = await _firestoreService.getPosts();
      _posts = docs.map((doc) => PostModel.fromFirestore(doc)).toList();
      // Filter out deleted and suspended posts
      _posts = _posts.where((post) => post.isActive).toList();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error fetching posts';
    }

    _setLoading(false);
  }

  Future<void> fetchSavedPosts() async {
    if (_auth.currentUser == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      List<DocumentSnapshot> savedDocs = await _firestoreService.getSavedPosts(
        _auth.currentUser!.uid,
      );
      _savedPostIds.clear();
      for (var doc in savedDocs) {
        _savedPostIds.add(doc.id);
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error fetching saved posts';
    }

    _setLoading(false);
  }

  Future<void> uploadPost({
    required String caption,
    required String mediaUrl,
    required String mediaType,
    List<String> tags = const [],
    String? challengeId,
  }) async {
    if (_auth.currentUser == null) return;

    _setLoading(true);

    try {
      PostModel newPost = PostModel(
        id: '',
        userId: _auth.currentUser!.uid,
        caption: caption,
        mediaUrl: mediaUrl,
        mediaType: mediaType,
        tags: tags,
        createdAt: Timestamp.now(),
        challengeId: challengeId ?? '',
      );

      String postId = await _firestoreService.createPost(newPost);

      // If this is a challenge submission, create a submission record
      if (challengeId != null && challengeId.isNotEmpty) {
        await _createChallengeSubmission(challengeId, postId);
      }

      await fetchPosts();
    } catch (e) {
      _errorMessage = 'Error uploading post';
    }

    _setLoading(false);
  }

  Future<void> _createChallengeSubmission(
    String challengeId,
    String postId,
  ) async {
    try {
      // Get current user data
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .get();

      String username = 'Unknown';
      if (userDoc.exists) {
        Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
        username = userData['username'] ?? 'Unknown';
      }

      // Create challenge submission
      await FirebaseFirestore.instance.collection('challengeSubmissions').add({
        'challengeId': challengeId,
        'userId': _auth.currentUser!.uid,
        'username': username,
        'postId': postId,
        'submittedAt': Timestamp.now(),
        'isSelected': false,
      });
    } catch (e) {
      debugPrint('Error creating challenge submission: $e');
    }
  }

  Future<void> toggleLike(String postId) async {
    if (_auth.currentUser == null) return;

    try {
      // Get post details to find the owner
      DocumentSnapshot postDoc = await FirebaseFirestore.instance
          .collection(AppConstants.postsCollection)
          .doc(postId)
          .get();

      if (postDoc.exists) {
        Map<String, dynamic> postData = postDoc.data() as Map<String, dynamic>;
        String postOwnerId = postData['userId'] ?? '';
        String currentUserId = _auth.currentUser!.uid;

        // Don't create notification if liking own post
        if (postOwnerId != currentUserId) {
          await _firestoreService.toggleLike(postId);
          await _createLikeNotification(postOwnerId, postId, currentUserId);
        } else {
          await _firestoreService.toggleLike(postId);
        }
      }

      await fetchPosts();
    } catch (e) {
      _errorMessage = 'Error toggling like';
      notifyListeners();
    }
  }

  Future<void> _createLikeNotification(
    String postOwnerId,
    String postId,
    String senderId,
  ) async {
    try {
      // Get sender's username
      DocumentSnapshot senderDoc = await FirebaseFirestore.instance
          .collection(AppConstants.usersCollection)
          .doc(senderId)
          .get();

      String senderUsername = 'Someone';
      if (senderDoc.exists) {
        Map<String, dynamic> senderData =
            senderDoc.data() as Map<String, dynamic>;
        senderUsername = senderData['username'] ?? 'Someone';
      }

      NotificationModel notification = NotificationModel(
        userId: postOwnerId,
        senderId: senderId,
        type: 'like',
        postId: postId,
        title: 'New Like ⭐',
        body: '$senderUsername liked your post.',
        createdAt: Timestamp.now(),
        isRead: false,
      );

      await FirebaseFirestore.instance
          .collection(AppConstants.notificationsCollection)
          .add(notification.toFirestore());
    } catch (e) {
      // Error creating notification, but don't fail the like operation
      debugPrint('Error creating notification: $e');
    }
  }

  Future<void> toggleSave(String postId) async {
    if (_auth.currentUser == null) return;

    try {
      if (_savedPostIds.contains(postId)) {
        _savedPostIds.remove(postId);
        await _firestoreService.unsavePost(_auth.currentUser!.uid, postId);
      } else {
        _savedPostIds.add(postId);
        await _firestoreService.savePost(_auth.currentUser!.uid, postId);
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error toggling save';
      notifyListeners();
    }
  }

  Future<void> clearSaved() async {
    if (_auth.currentUser == null) return;

    try {
      await _firestoreService.clearSavedPosts(_auth.currentUser!.uid);
      _savedPostIds.clear();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error clearing saved posts';
    }
  }

  int get savedCount => _savedPostIds.length;

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
