import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/constants.dart';
import '../models/challenge_model.dart';
import '../models/challenge_submission_model.dart';

// Type alias for backward compatibility
typedef ChallengeSubmission = ChallengeSubmissionModel;

class ChallengeProvider with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<ChallengeModel> _challenges = [];
  List<ChallengeSubmissionModel> _submissions = [];
  bool _isLoading = false;
  String? _errorMessage = '';

  List<ChallengeModel> get challenges => _challenges;
  List<ChallengeSubmissionModel> get submissions => _submissions;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<bool> _isCurrentUserModerator() async {
    if (_auth.currentUser == null) return false;

    try {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection(AppConstants.usersCollection)
          .doc(_auth.currentUser!.uid)
          .get();

      if (userDoc.exists) {
        Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
        return userData['isModerator'] ?? false;
      }
    } catch (e) {
      debugPrint('Error checking moderator status: $e');
    }

    return false;
  }

  Future<void> fetchChallenges() async {
    _setLoading(true);
    _errorMessage = null;

    try {
      // Fetch challenges from Firestore
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('challenges')
          .orderBy('createdAt', descending: true)
          .get();

      _challenges = snapshot.docs
          .map((doc) => ChallengeModel.fromFirestore(doc))
          .toList();

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error fetching challenges: $e';
      debugPrint('Error fetching challenges: $e');
    }

    _setLoading(false);
  }

  Future<void> createChallenge({
    required String title,
    required String description,
    required int rewardPoints,
    required Timestamp deadline,
    String imageUrl = '',
    String type = 'daily',
    Timestamp? startDate,
    Timestamp? endDate,
  }) async {
    if (!await _isCurrentUserModerator()) {
      _errorMessage = 'Only moderators can create challenges';
      notifyListeners();
      return;
    }

    _setLoading(true);
    _errorMessage = null;

    try {
      final challenge = ChallengeModel(
        id: '',
        title: title,
        description: description,
        rewardPoints: rewardPoints,
        deadline: deadline,
        createdAt: Timestamp.now(),
        creatorId: _auth.currentUser!.uid,
        imageUrl: imageUrl,
        participantCount: 0,
        type: type,
        startDate: startDate,
        endDate: endDate,
      );

      await FirebaseFirestore.instance
          .collection(AppConstants.challengesCollection)
          .add(challenge.toMap());

      await fetchChallenges(); // Refresh the list
    } catch (e) {
      _errorMessage = 'Error creating challenge';
    }

    _setLoading(false);
  }

  Future<void> updateChallenge({
    required String challengeId,
    required String title,
    required String description,
    required int rewardPoints,
    required Timestamp deadline,
    String imageUrl = '',
    String type = 'daily',
    Timestamp? startDate,
    Timestamp? endDate,
  }) async {
    if (!await _isCurrentUserModerator()) {
      _errorMessage = 'Only moderators can update challenges';
      notifyListeners();
      return;
    }

    _setLoading(true);
    _errorMessage = null;

    try {
      // Get existing challenge to verify it exists
      DocumentSnapshot challengeDoc = await FirebaseFirestore.instance
          .collection('challenges')
          .doc(challengeId)
          .get();

      if (!challengeDoc.exists) {
        _errorMessage = 'Challenge not found';
        return;
      }

      await FirebaseFirestore.instance
          .collection('challenges')
          .doc(challengeId)
          .update({
            'title': title,
            'description': description,
            'rewardPoints': rewardPoints,
            'deadline': deadline,
            'imageUrl': imageUrl,
            'type': type,
            'startDate': startDate,
            'endDate': endDate,
            'updatedAt': Timestamp.now(),
          });

      await fetchChallenges(); // Refresh list
    } catch (e) {
      _errorMessage = 'Error updating challenge';
      debugPrint('Error updating challenge: $e');
    }

    _setLoading(false);
  }

  Future<void> fetchUserSubmissions() async {
    if (_auth.currentUser == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection(AppConstants.challengeSubmissionsCollection)
          .where('userId', isEqualTo: _auth.currentUser!.uid)
          .orderBy('createdAt', descending: true)
          .get();

      _submissions = snapshot.docs
          .map((doc) => ChallengeSubmission.fromFirestore(doc))
          .toList();

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error fetching submissions';
    }

    _setLoading(false);
  }

  Future<void> submitChallenge(String challengeId, String postId) async {
    if (_auth.currentUser == null) return;

    // DEBUG: Log current user info to identify the issue
    debugPrint('=== DEBUG: submitChallenge called ===');
    debugPrint('Current user UID: ${_auth.currentUser!.uid}');
    debugPrint('Current user email: ${_auth.currentUser!.email}');
    debugPrint('Challenge ID: $challengeId');
    debugPrint('Post ID: $postId');

    // First refresh submissions to get latest data for current user
    await fetchUserSubmissions();

    _setLoading(true);
    _errorMessage = null;

    try {
      // Check if user has already submitted to this challenge
      bool hasAlreadySubmitted = _submissions.any(
        (submission) => submission.challengeId == challengeId,
      );

      debugPrint('User has already submitted: $hasAlreadySubmitted');

      ChallengeSubmission submission = ChallengeSubmission(
        id: '', // Will be set by Firestore
        challengeId: challengeId,
        postId: postId,
        userId: _auth.currentUser!.uid,
        username: '', // Will be filled by auth provider or left empty
        submittedAt: Timestamp.now(),
      );

      DocumentReference docRef = await FirebaseFirestore.instance
          .collection(AppConstants.challengeSubmissionsCollection)
          .add(submission.toMap());

      // Create a new submission with the actual ID
      ChallengeSubmission submissionWithId = ChallengeSubmission(
        id: docRef.id,
        challengeId: submission.challengeId,
        postId: submission.postId,
        userId: submission.userId,
        username: submission.username,
        submittedAt: submission.submittedAt,
        isSelected: submission.isSelected,
        selectedAt: submission.selectedAt,
        selectedBy: submission.selectedBy,
      );

      // Add submission with proper ID to local list
      _submissions.insert(0, submissionWithId);

      debugPrint(
        'Created submission with ID: ${docRef.id} for user: ${_auth.currentUser!.uid}',
      );

      // Only increment participant count if this is user's first submission to this challenge
      if (!hasAlreadySubmitted) {
        debugPrint(
          'Incrementing participant count for challenge: $challengeId',
        );
        // Increment participant count for the challenge
        await FirebaseFirestore.instance
            .collection('challenges')
            .doc(challengeId)
            .update({'participantCount': FieldValue.increment(1)});

        // Update local challenge participant count
        int challengeIndex = _challenges.indexWhere((c) => c.id == challengeId);
        if (challengeIndex != -1) {
          ChallengeModel updatedChallenge = _challenges[challengeIndex]
              .copyWith(
                participantCount:
                    _challenges[challengeIndex].participantCount + 1,
              );
          _challenges[challengeIndex] = updatedChallenge;
        }
      }

      notifyListeners();
    } catch (e) {
      debugPrint('ERROR in submitChallenge: $e');
      _errorMessage = 'Error submitting challenge';
    }

    _setLoading(false);
  }

  Future<void> updateSubmissionStatus(
    String submissionId,
    String status,
  ) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      await FirebaseFirestore.instance
          .collection(AppConstants.challengeSubmissionsCollection)
          .doc(submissionId)
          .update({'status': status});

      int index = _submissions.indexWhere((s) => s.id == submissionId);
      if (index != -1) {
        // Create new submission with updated selection status
        ChallengeSubmission updatedSubmission = ChallengeSubmission(
          id: _submissions[index].id,
          challengeId: _submissions[index].challengeId,
          postId: _submissions[index].postId,
          userId: _submissions[index].userId,
          username: _submissions[index].username,
          submittedAt: _submissions[index].submittedAt,
          isSelected: status == AppConstants.approvedStatus,
          selectedAt: status == AppConstants.approvedStatus
              ? Timestamp.now()
              : _submissions[index].selectedAt,
          selectedBy: status == AppConstants.approvedStatus
              ? _auth.currentUser?.uid
              : _submissions[index].selectedBy,
        );

        _submissions[index] = updatedSubmission;

        if (status == AppConstants.approvedStatus) {
          await _awardChallengePoints(_submissions[index]);
        }

        notifyListeners();
      }
    } catch (e) {
      _errorMessage = 'Error updating submission';
    }

    _setLoading(false);
  }

  Future<void> _awardChallengePoints(ChallengeSubmission submission) async {
    try {
      ChallengeModel? challenge = _challenges.firstWhere(
        (c) => c.id == submission.challengeId,
        orElse: () => ChallengeModel.empty(),
      );

      if (challenge.id.isEmpty) return;

      await FirebaseFirestore.instance
          .collection(AppConstants.usersCollection)
          .doc(submission.userId)
          .update({'points': FieldValue.increment(challenge.rewardPoints)});
    } catch (e) {
      debugPrint('Error awarding points: $e');
    }
  }

  ChallengeModel? getChallengeById(String challengeId) {
    try {
      return _challenges.firstWhere((challenge) => challenge.id == challengeId);
    } catch (e) {
      return null;
    }
  }

  List<ChallengeSubmission> getPendingSubmissions() {
    return _submissions.where((submission) => !submission.isSelected).toList();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> deleteChallenge(String challengeId) async {
    if (_auth.currentUser == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      // Get the challenge to check if current user is the creator
      DocumentSnapshot challengeDoc = await FirebaseFirestore.instance
          .collection('challenges')
          .doc(challengeId)
          .get();

      if (!challengeDoc.exists) {
        _errorMessage = 'Challenge not found';
        return;
      }

      Map<String, dynamic> challengeData =
          challengeDoc.data() as Map<String, dynamic>;
      String creatorId = challengeData['creatorId'] ?? '';

      // Only allow creator or moderator to delete
      bool isCreator = _auth.currentUser!.uid == creatorId;
      bool isModerator = await _isCurrentUserModerator();

      if (!isCreator && !isModerator) {
        _errorMessage =
            'Only challenge creator or moderators can delete challenges';
        return;
      }

      // Delete the challenge
      await FirebaseFirestore.instance
          .collection('challenges')
          .doc(challengeId)
          .delete();

      // Remove from local list
      _challenges.removeWhere((challenge) => challenge.id == challengeId);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error deleting challenge: $e';
      debugPrint('Error deleting challenge: $e');
    }

    _setLoading(false);
  }

  Future<void> deleteMultipleChallenges(List<String> challengeIds) async {
    if (_auth.currentUser == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      bool isModerator = await _isCurrentUserModerator();

      // Check each challenge for deletion permissions
      for (String challengeId in challengeIds) {
        DocumentSnapshot challengeDoc = await FirebaseFirestore.instance
            .collection('challenges')
            .doc(challengeId)
            .get();

        if (!challengeDoc.exists) continue;

        Map<String, dynamic> challengeData =
            challengeDoc.data() as Map<String, dynamic>;
        String creatorId = challengeData['creatorId'] ?? '';

        // Only allow creator or moderator to delete
        bool isCreator = _auth.currentUser!.uid == creatorId;

        if (!isCreator && !isModerator) {
          _errorMessage =
              'Only challenge creator or moderators can delete challenges';
          return;
        }
      }

      // Delete all challenges
      WriteBatch batch = FirebaseFirestore.instance.batch();
      for (String challengeId in challengeIds) {
        DocumentReference challengeRef = FirebaseFirestore.instance
            .collection('challenges')
            .doc(challengeId);
        batch.delete(challengeRef);
      }

      await batch.commit();

      // Remove from local list
      _challenges.removeWhere(
        (challenge) => challengeIds.contains(challenge.id),
      );
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error deleting challenges: $e';
      debugPrint('Error deleting challenges: $e');
    }

    _setLoading(false);
  }

  Future<void> updateChallengeWinner(
    String challengeId,
    String winnerId,
    String winnerUsername,
    String moderatorId,
  ) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      await FirebaseFirestore.instance
          .collection('challenges')
          .doc(challengeId)
          .update({
            'winnerId': winnerId,
            'winnerUsername': winnerUsername,
            'winnerAnnouncedAt': Timestamp.now(),
            'isDeliberation': false,
          });

      // Update the local challenges list
      int challengeIndex = _challenges.indexWhere((c) => c.id == challengeId);
      if (challengeIndex != -1) {
        ChallengeModel updatedChallenge = _challenges[challengeIndex].copyWith(
          winnerId: winnerId,
          winnerUsername: winnerUsername,
          winnerAnnouncedAt: Timestamp.now(),
          isDeliberation: false,
        );
        _challenges[challengeIndex] = updatedChallenge;
        notifyListeners();
      }
    } catch (e) {
      _errorMessage = 'Error updating challenge winner: $e';
      debugPrint('Error updating challenge winner: $e');
    }

    _setLoading(false);
  }
}
