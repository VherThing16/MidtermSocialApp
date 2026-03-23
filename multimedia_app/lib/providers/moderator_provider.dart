import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/post_action_model.dart';
import '../models/notification_model.dart';
import '../models/swipe_match_models.dart';
import '../models/user_model.dart';
import '../core/constants.dart';

class ModeratorProvider with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<PostActionModel> _postActions = [];
  List<PostPetitionModel> _petitions = [];
  List<TriviaQuestion> _customQuestions = [];
  Map<Difficulty, int> _pointsSettings = {};
  bool _isLoading = false;
  String? _errorMessage;

  List<PostActionModel> get postActions => _postActions;
  List<PostPetitionModel> get petitions => _petitions;
  List<TriviaQuestion> get customQuestions => _customQuestions;
  Map<Difficulty, int> get pointsSettings => _pointsSettings;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<bool> isModerator() async {
    if (_auth.currentUser == null) return false;

    try {
      // Add timeout to prevent hanging
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .get()
          .timeout(const Duration(seconds: 10));

      if (userDoc.exists) {
        Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
        bool isMod = userData['isModerator'] == true;
        debugPrint('User ${_auth.currentUser!.uid} moderator status: $isMod');
        return isMod;
      } else {
        debugPrint(
          'User document does not exist for ${_auth.currentUser!.uid}',
        );
        return false;
      }
    } catch (e) {
      debugPrint('Error checking moderator status: $e');
      return false;
    }
  }

  Future<void> suspendPost(String postId, String userId, String reason) async {
    if (_auth.currentUser == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      // Check if moderator
      bool isMod = await isModerator();
      if (!isMod) {
        throw Exception('Only moderators can suspend posts');
      }

      // Create post action record
      PostActionModel action = PostActionModel(
        id: '',
        postId: postId,
        userId: userId,
        moderatorId: _auth.currentUser!.uid,
        actionType: PostActionType.suspend,
        status: PostActionStatus.approved,
        reason: reason,
        createdAt: Timestamp.now(),
        reviewedAt: Timestamp.now(),
      );

      // Save action to database
      await FirebaseFirestore.instance
          .collection('postActions')
          .add(action.toMap());

      // Update post to mark as suspended
      await FirebaseFirestore.instance
          .collection(AppConstants.postsCollection)
          .doc(postId)
          .update({
            'isSuspended': true,
            'suspensionReason': reason,
            'suspendedAt': Timestamp.now(),
          });

      // Send notification to user
      await _sendModerationNotification(
        userId: userId,
        postId: postId,
        actionType: 'suspend',
        reason: reason,
        moderatorId: _auth.currentUser!.uid,
      );

      await fetchPostActions();
    } catch (e) {
      _errorMessage = 'Error suspending post: ${e.toString()}';
    }

    _setLoading(false);
  }

  Future<void> deletePost(String postId, String userId, String reason) async {
    if (_auth.currentUser == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      // Check if moderator
      bool isMod = await isModerator();
      if (!isMod) {
        throw Exception('Only moderators can delete posts');
      }

      // Create post action record
      PostActionModel action = PostActionModel(
        id: '',
        postId: postId,
        userId: userId,
        moderatorId: _auth.currentUser!.uid,
        actionType: PostActionType.delete,
        status: PostActionStatus.approved,
        reason: reason,
        createdAt: Timestamp.now(),
        reviewedAt: Timestamp.now(),
      );

      // Save action to database
      await FirebaseFirestore.instance
          .collection('postActions')
          .add(action.toMap());

      // Update post to mark as deleted
      await FirebaseFirestore.instance
          .collection(AppConstants.postsCollection)
          .doc(postId)
          .update({
            'isDeleted': true,
            'deletionReason': reason,
            'deletedAt': Timestamp.now(),
          });

      // Send notification to user
      await _sendModerationNotification(
        userId: userId,
        postId: postId,
        actionType: 'delete',
        reason: reason,
        moderatorId: _auth.currentUser!.uid,
      );

      await fetchPostActions();
    } catch (e) {
      _errorMessage = 'Error deleting post: ${e.toString()}';
    }

    _setLoading(false);
  }

  Future<void> restorePost(String postId, String userId) async {
    if (_auth.currentUser == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      // Check if moderator
      bool isMod = await isModerator();
      if (!isMod) {
        throw Exception('Only moderators can restore posts');
      }

      // Create post action record
      PostActionModel action = PostActionModel(
        id: '',
        postId: postId,
        userId: userId,
        moderatorId: _auth.currentUser!.uid,
        actionType: PostActionType.restore,
        status: PostActionStatus.approved,
        reason: 'Post restored after review',
        createdAt: Timestamp.now(),
        reviewedAt: Timestamp.now(),
      );

      // Save action to database
      await FirebaseFirestore.instance
          .collection('postActions')
          .add(action.toMap());

      // Update post to remove suspension/deletion
      await FirebaseFirestore.instance
          .collection(AppConstants.postsCollection)
          .doc(postId)
          .update({
            'isSuspended': false,
            'isDeleted': false,
            'suspensionReason': null,
            'deletionReason': null,
            'suspendedAt': null,
            'deletedAt': null,
          });

      // Send notification to user
      await _sendModerationNotification(
        userId: userId,
        postId: postId,
        actionType: 'restore',
        reason: 'Your post has been restored',
        moderatorId: _auth.currentUser!.uid,
      );

      await fetchPostActions();
    } catch (e) {
      _errorMessage = 'Error restoring post: ${e.toString()}';
    }

    _setLoading(false);
  }

  Future<void> submitPetition(String postActionId, String reason) async {
    if (_auth.currentUser == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      // Get the post action to verify user ownership
      DocumentSnapshot actionDoc = await FirebaseFirestore.instance
          .collection('postActions')
          .doc(postActionId)
          .get();

      if (!actionDoc.exists) {
        throw Exception('Post action not found');
      }

      Map<String, dynamic> actionData =
          actionDoc.data() as Map<String, dynamic>;
      String postOwnerId = actionData['userId'] ?? '';

      if (postOwnerId != _auth.currentUser!.uid) {
        throw Exception('You can only petition your own post actions');
      }

      // Create petition
      PostPetitionModel petition = PostPetitionModel(
        id: '',
        postActionId: postActionId,
        userId: _auth.currentUser!.uid,
        reason: reason,
        createdAt: Timestamp.now(),
      );

      // Save petition
      DocumentReference petitionRef = await FirebaseFirestore.instance
          .collection('postPetitions')
          .add(petition.toMap());

      // Update post action with petition ID
      await FirebaseFirestore.instance
          .collection('postActions')
          .doc(postActionId)
          .update({'petitionId': petitionRef.id});

      // Notify moderators
      await _notifyModeratorsOfPetition(petitionRef.id, postActionId, reason);

      await fetchPetitions();
    } catch (e) {
      _errorMessage = 'Error submitting petition: ${e.toString()}';
    }

    _setLoading(false);
  }

  Future<void> reviewPetition(
    String petitionId,
    bool approve,
    String? reviewNote,
  ) async {
    if (_auth.currentUser == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      // Check if moderator
      bool isMod = await isModerator();
      if (!isMod) {
        throw Exception('Only moderators can review petitions');
      }

      // Get petition details
      DocumentSnapshot petitionDoc = await FirebaseFirestore.instance
          .collection('postPetitions')
          .doc(petitionId)
          .get();

      if (!petitionDoc.exists) {
        throw Exception('Petition not found');
      }

      PostPetitionModel petition = PostPetitionModel.fromFirestore(petitionDoc);

      // Update petition status
      await FirebaseFirestore.instance
          .collection('postPetitions')
          .doc(petitionId)
          .update({
            'status': approve ? 'approved' : 'rejected',
            'reviewedAt': Timestamp.now(),
            'reviewNote': reviewNote,
          });

      // Get post action details
      DocumentSnapshot actionDoc = await FirebaseFirestore.instance
          .collection('postActions')
          .doc(petition.postActionId)
          .get();

      if (actionDoc.exists) {
        PostActionModel action = PostActionModel.fromFirestore(actionDoc);

        if (approve) {
          // Restore the post if petition is approved
          await restorePost(action.postId, action.userId);
        }

        // Send notification to user about petition result
        await _sendPetitionResultNotification(
          userId: petition.userId,
          approved: approve,
          reviewNote: reviewNote,
          postId: action.postId,
        );
      }

      await fetchPetitions();
    } catch (e) {
      _errorMessage = 'Error reviewing petition: ${e.toString()}';
    }

    _setLoading(false);
  }

  Future<void> fetchPostActions() async {
    _setLoading(true);
    _errorMessage = null;

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('postActions')
          .orderBy('createdAt', descending: true)
          .get();

      _postActions = snapshot.docs
          .map((doc) => PostActionModel.fromFirestore(doc))
          .toList();

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error fetching post actions';
    }

    _setLoading(false);
  }

  Future<void> fetchPetitions() async {
    _setLoading(true);
    _errorMessage = null;

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('postPetitions')
          .orderBy('createdAt', descending: true)
          .get();

      _petitions = snapshot.docs
          .map((doc) => PostPetitionModel.fromFirestore(doc))
          .toList();

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error fetching petitions';
    }

    _setLoading(false);
  }

  // Game Moderation Methods
  Future<void> loadModeratorGameData() async {
    bool isMod = await isModerator();
    if (!isMod) {
      _errorMessage = 'Access denied: Moderator privileges required';
      notifyListeners();
      return;
    }

    _setLoading(true);
    _errorMessage = null;

    try {
      await Future.wait([_loadCustomQuestions(), _loadPointsSettings()]);
    } catch (e) {
      _errorMessage = 'Error loading moderator game data: $e';
    }

    _setLoading(false);
  }

  Future<void> _loadCustomQuestions() async {
    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('custom_trivia_questions')
          .orderBy('createdAt', descending: true)
          .get();

      _customQuestions = snapshot.docs
          .map((doc) => TriviaQuestion.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Error loading custom questions: $e');
    }
  }

  Future<void> _loadPointsSettings() async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('settings')
          .doc('points_settings')
          .get();

      if (doc.exists) {
        Map data = doc.data() as Map<String, dynamic>;
        _pointsSettings = {
          Difficulty.easy: data['easy'] ?? 2,
          Difficulty.normal: data['normal'] ?? 3,
          Difficulty.difficult: data['difficult'] ?? 4,
        };
      } else {
        // Initialize with default values
        _pointsSettings = {
          Difficulty.easy: 2,
          Difficulty.normal: 3,
          Difficulty.difficult: 4,
        };
        await _savePointsSettings();
      }
    } catch (e) {
      throw Exception('Error loading points settings: $e');
    }
  }

  Future<void> _savePointsSettings() async {
    try {
      await FirebaseFirestore.instance
          .collection('settings')
          .doc('points_settings')
          .set({
            'easy': _pointsSettings[Difficulty.easy],
            'normal': _pointsSettings[Difficulty.normal],
            'difficult': _pointsSettings[Difficulty.difficult],
          });
    } catch (e) {
      throw Exception('Error saving points settings: $e');
    }
  }

  Future<void> updatePoints(Difficulty difficulty, int points) async {
    bool isMod = await isModerator();
    if (!isMod) {
      _errorMessage = 'Access denied: Moderator privileges required';
      notifyListeners();
      return;
    }

    _setLoading(true);
    _errorMessage = null;

    try {
      _pointsSettings[difficulty] = points;
      await _savePointsSettings();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error updating points: $e';
    }

    _setLoading(false);
  }

  Future<void> addCustomQuestion({
    required String statement,
    required bool isCorrect,
    required String explanation,
    required Difficulty difficulty,
    required String category,
  }) async {
    bool isMod = await isModerator();
    if (!isMod) {
      _errorMessage = 'Access denied: Moderator privileges required';
      notifyListeners();
      return;
    }

    _setLoading(true);
    _errorMessage = null;

    try {
      final question = TriviaQuestion(
        id: FirebaseFirestore.instance
            .collection('custom_trivia_questions')
            .doc()
            .id,
        statement: statement,
        isCorrect: isCorrect,
        explanation: explanation,
        difficulty: difficulty,
        category: category,
        createdAt: Timestamp.now(),
        createdBy: _auth.currentUser?.uid,
      );

      await FirebaseFirestore.instance
          .collection('custom_trivia_questions')
          .doc(question.id)
          .set(question.toMap());

      _customQuestions.insert(0, question);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error adding question: $e';
    }

    _setLoading(false);
  }

  Future<void> updateCustomQuestion(TriviaQuestion question) async {
    bool isMod = await isModerator();
    if (!isMod) {
      _errorMessage = 'Access denied: Moderator privileges required';
      notifyListeners();
      return;
    }

    _setLoading(true);
    _errorMessage = null;

    try {
      await FirebaseFirestore.instance
          .collection('custom_trivia_questions')
          .doc(question.id)
          .update(question.toMap());

      final index = _customQuestions.indexWhere((q) => q.id == question.id);
      if (index != -1) {
        _customQuestions[index] = question;
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = 'Error updating question: $e';
    }

    _setLoading(false);
  }

  Future<void> deleteCustomQuestion(String questionId) async {
    bool isMod = await isModerator();
    if (!isMod) {
      _errorMessage = 'Access denied: Moderator privileges required';
      notifyListeners();
      return;
    }

    _setLoading(true);
    _errorMessage = null;

    try {
      await FirebaseFirestore.instance
          .collection('custom_trivia_questions')
          .doc(questionId)
          .delete();

      _customQuestions.removeWhere((q) => q.id == questionId);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error deleting question: $e';
    }

    _setLoading(false);
  }

  Future<void> toggleQuestionActive(String questionId) async {
    final question = _customQuestions.firstWhere((q) => q.id == questionId);
    final updatedQuestion = question.copyWith(isActive: !question.isActive);

    await updateCustomQuestion(updatedQuestion);
  }

  Future<List<UserModel>> getUsers({int limit = 50}) async {
    bool isMod = await isModerator();
    if (!isMod) {
      throw Exception('Access denied: Moderator privileges required');
    }

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('username', isNotEqualTo: 'OLDEST DREAM')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
    } catch (e) {
      throw Exception('Error fetching users: $e');
    }
  }

  Future<void> updateUserPoints(String userId, int points) async {
    bool isMod = await isModerator();
    if (!isMod) {
      _errorMessage = 'Access denied: Moderator privileges required';
      notifyListeners();
      return;
    }

    _setLoading(true);
    _errorMessage = null;

    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'points': points,
      });
    } catch (e) {
      _errorMessage = 'Error updating user points: $e';
    }

    _setLoading(false);
  }

  Future<void> _sendModerationNotification({
    required String userId,
    required String postId,
    required String actionType,
    required String reason,
    required String moderatorId,
  }) async {
    try {
      // Get moderator username
      DocumentSnapshot modDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(moderatorId)
          .get();

      String moderatorName = 'Moderator';
      if (modDoc.exists) {
        Map<String, dynamic> modData = modDoc.data() as Map<String, dynamic>;
        moderatorName = modData['username'] ?? 'Moderator';
      }

      String title = actionType == 'suspend'
          ? 'Post Suspended'
          : actionType == 'delete'
          ? 'Post Removed'
          : 'Post Restored';

      String body = actionType == 'restore'
          ? 'Good news! Your post has been restored and is now active again.'
          : 'Your post has been ${actionType}d by $moderatorName. Reason: $reason';

      NotificationModel notification = NotificationModel(
        userId: userId,
        senderId: moderatorId,
        type: 'moderation',
        postId: postId,
        title: title,
        body: body,
        createdAt: Timestamp.now(),
        isRead: false,
      );

      await FirebaseFirestore.instance
          .collection(AppConstants.notificationsCollection)
          .add(notification.toFirestore());
    } catch (e) {
      debugPrint('Error sending moderation notification: $e');
    }
  }

  Future<void> _notifyModeratorsOfPetition(
    String petitionId,
    String postActionId,
    String reason,
  ) async {
    try {
      // Get all moderators
      QuerySnapshot moderatorsSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('isModerator', isEqualTo: true)
          .get();

      for (DocumentSnapshot moderatorDoc in moderatorsSnapshot.docs) {
        NotificationModel notification = NotificationModel(
          userId: moderatorDoc.id,
          senderId: _auth.currentUser!.uid,
          type: 'petition',
          title: 'New Post Petition',
          body: 'A user has submitted a petition for post review: $reason',
          createdAt: Timestamp.now(),
          isRead: false,
          data: {'petitionId': petitionId, 'postActionId': postActionId},
        );

        await FirebaseFirestore.instance
            .collection(AppConstants.notificationsCollection)
            .add(notification.toFirestore());
      }
    } catch (e) {
      debugPrint('Error notifying moderators: $e');
    }
  }

  Future<void> _sendPetitionResultNotification({
    required String userId,
    required bool approved,
    String? reviewNote,
    required String postId,
  }) async {
    try {
      String title = approved ? 'Petition Approved' : 'Petition Rejected';
      String body = approved
          ? 'Your petition has been approved. Your post has been restored.'
          : 'Your petition has been rejected. ${reviewNote != null ? 'Reason: $reviewNote' : ''}';

      NotificationModel notification = NotificationModel(
        userId: userId,
        senderId: _auth.currentUser!.uid,
        type: 'petition_result',
        postId: postId,
        title: title,
        body: body,
        createdAt: Timestamp.now(),
        isRead: false,
      );

      await FirebaseFirestore.instance
          .collection(AppConstants.notificationsCollection)
          .add(notification.toFirestore());
    } catch (e) {
      debugPrint('Error sending petition result notification: $e');
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
