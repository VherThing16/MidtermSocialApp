import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firestore_service.dart';
import '../models/game_score_model.dart';
import '../models/post_model.dart';

class GameProvider with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirestoreService _firestoreService = FirestoreService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  GameScoreModel? _gameScore;
  List<PostModel> _challengePosts = [];
  int _currentScore = 0;
  int _currentIndex = 0;
  int _streak = 0;
  bool _isLoading = false;
  String? _errorMessage;

  GameScoreModel? get gameScore => _gameScore;
  List<PostModel> get challengePosts => _challengePosts;
  int get currentScore => _currentScore;
  int get currentIndex => _currentIndex;
  int get streak => _streak;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  static const List<String> categories = [
    'Design',
    'Fashion',
    'Photography',
    'Art',
  ];

  Future<void> fetchGameScore() async {
    if (_auth.currentUser == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      DocumentSnapshot doc = await _firestore
          .collection('game_scores')
          .doc(_auth.currentUser!.uid)
          .get();

      if (doc.exists) {
        _gameScore = GameScoreModel.fromFirestore(doc);
      } else {
        _gameScore = GameScoreModel(
          userId: _auth.currentUser!.uid,
          lastPlayed: Timestamp.now(),
        );
        await _saveGameScore();
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error fetching game score';
    }

    _setLoading(false);
  }

  Future<void> fetchChallengePosts() async {
    _setLoading(true);
    _errorMessage = null;

    try {
      List<DocumentSnapshot> docs = await _firestoreService.getPosts(limit: 20);
      _challengePosts = docs
          .map((doc) => PostModel.fromFirestore(doc))
          .where((post) => post.tags.isNotEmpty)
          .toList();

      _resetCurrentGame();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error fetching challenge posts';
    }

    _setLoading(false);
  }

  Future<void> swipePost(String category) async {
    if (_currentIndex >= _challengePosts.length || _auth.currentUser == null) {
      return;
    }

    PostModel currentPost = _challengePosts[_currentIndex];
    bool isCorrect = currentPost.tags.contains(category);

    if (isCorrect) {
      _currentScore += 10;
      _streak++;

      if (_streak >= 3) {
        _currentScore += 5; // Bonus for streak
      }
    } else {
      _streak = 0;
    }

    _currentIndex++;

    if (_currentIndex >= _challengePosts.length) {
      await _completeGame();
    }

    notifyListeners();
  }

  Future<void> _completeGame() async {
    if (_gameScore == null || _auth.currentUser == null) return;

    int totalSwipes = _gameScore!.totalSwipes + _challengePosts.length;
    int correctMatches = _gameScore!.correctMatches + (_currentScore ~/ 10);
    int totalScore = _gameScore!.totalScore + _currentScore;
    int newLevel = _gameScore!.level;

    if (totalScore >= _gameScore!.nextLevelScore) {
      newLevel++;
    }

    _gameScore = _gameScore!.copyWith(
      totalScore: totalScore,
      totalSwipes: totalSwipes,
      correctMatches: correctMatches,
      level: newLevel,
      streak: _streak > _gameScore!.streak ? _streak : _gameScore!.streak,
      lastPlayed: Timestamp.now(),
    );

    await _saveGameScore();
  }

  Future<void> _saveGameScore() async {
    if (_gameScore == null || _auth.currentUser == null) return;

    try {
      await _firestore
          .collection('game_scores')
          .doc(_auth.currentUser!.uid)
          .set(_gameScore!.toMap());
    } catch (e) {
      _errorMessage = 'Error saving game score';
    }
  }

  void _resetCurrentGame() {
    _currentScore = 0;
    _currentIndex = 0;
    _streak = 0;
  }

  Future<void> updateGameStats({
    required int totalScore,
    required double accuracy,
    required int streak,
  }) async {
    if (_auth.currentUser == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      // Get current game score
      await fetchGameScore();

      // Calculate new totals
      int newTotalScore = _gameScore!.totalScore + totalScore;
      int newStreak = streak > _gameScore!.streak ? streak : _gameScore!.streak;

      // Update game score with new values
      _gameScore = _gameScore!.copyWith(
        totalScore: newTotalScore,
        totalSwipes: _gameScore!.totalSwipes,
        correctMatches: _gameScore!.correctMatches,
        level: _gameScore!.level,
        streak: newStreak,
        lastPlayed: Timestamp.now(),
      );

      await _saveGameScore();
      print(
        '✅ Game stats updated: Total Score: $newTotalScore, Accuracy: $accuracy%, Streak: $newStreak',
      );
    } catch (e) {
      _errorMessage = 'Error updating game stats: $e';
    }

    _setLoading(false);
  }

  void resetGame() {
    _resetCurrentGame();
    notifyListeners();
  }

  bool get isGameComplete {
    return _currentIndex >= _challengePosts.length;
  }

  PostModel? get currentPost {
    if (_currentIndex < _challengePosts.length) {
      return _challengePosts[_currentIndex];
    }
    return null;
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
