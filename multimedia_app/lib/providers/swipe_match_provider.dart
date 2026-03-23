import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/swipe_match_models.dart';
import '../services/swipe_match_service.dart';
import '../services/firestore_service.dart';
import '../models/user_model.dart';
import '../providers/game_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SwipeMatchProvider with ChangeNotifier {
  final SwipeMatchService _swipeMatchService = SwipeMatchService();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Difficulty _selectedDifficulty = Difficulty.easy;
  SwipeMatchSession? _currentSession;
  List<TriviaQuestion> _currentQuestions = [];
  int _currentQuestionIndex = 0;
  bool _isLoading = false;
  String? _errorMessage;
  DailySwipeStats? _dailyStats;
  bool _canPlayMore = true;
  List<SwipeDirection> _userAnswers = []; // Track user answers
  bool _gameJustCompleted = false; // Track when game just completed

  // Getters
  Difficulty get selectedDifficulty => _selectedDifficulty;
  SwipeMatchSession? get currentSession => _currentSession;
  List<TriviaQuestion> get currentQuestions => _currentQuestions;
  List<SwipeDirection> get userAnswers => _userAnswers;
  bool get gameJustCompleted => _gameJustCompleted;
  TriviaQuestion? get currentQuestion {
    print(
      '🔍 DEBUG: _currentQuestionIndex=$_currentQuestionIndex, _currentQuestions.length=${_currentQuestions.length}',
    );
    if (_currentQuestions.isEmpty) {
      print('❌ DEBUG: _currentQuestions is EMPTY!');
      return null;
    }
    if (_currentQuestionIndex < 0) {
      print(
        '❌ DEBUG: _currentQuestionIndex is NEGATIVE: $_currentQuestionIndex',
      );
      return null;
    }
    if (_currentQuestionIndex >= _currentQuestions.length) {
      print(
        '❌ DEBUG: index=$_currentQuestionIndex >= total=${_currentQuestions.length}, returning null',
      );
      print(
        '❌ DEBUG: Available question IDs: ${_currentQuestions.map((q) => q.id).toList()}',
      );
      return null;
    }
    print(
      '📚 Current question getter: index=$_currentQuestionIndex, total=${_currentQuestions.length}, returning question',
    );
    try {
      final question = _currentQuestions[_currentQuestionIndex];
      print('✅ Successfully accessed question: ${question.id}');
      return question;
    } catch (e) {
      print('❌ ERROR accessing question at index $_currentQuestionIndex: $e');
      print('❌ Stack trace: ${StackTrace.current}');
      return null;
    }
  }

  int get currentQuestionIndex => _currentQuestionIndex;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DailySwipeStats? get dailyStats => _dailyStats;
  bool get canPlayMore => _canPlayMore;
  bool get hasActiveSession =>
      _currentSession != null && !_currentSession!.isCompleted;
  int get correctAnswers => _currentSession?.score ?? 0;
  int get totalQuestions => _currentSession?.totalQuestions ?? 0;
  double get accuracy => _currentSession?.accuracy ?? 0.0;

  void setDifficulty(Difficulty difficulty) {
    _selectedDifficulty = difficulty;
    notifyListeners();
  }

  Future<void> checkDailyLimit() async {
    print('🔍 checkDailyLimit called');
    if (_auth.currentUser == null) {
      print('❌ No current user, returning');
      return;
    }

    print('⏳ Setting loading to true');
    _setLoading(true);
    _errorMessage = null;

    try {
      print('📊 Getting daily stats for user: ${_auth.currentUser!.uid}');
      final stats = await _swipeMatchService.getDailyStats(
        _auth
            .currentUser!
            .uid, // This is correct - service expects userId internally
      );
      _dailyStats = stats;
      print('✅ Daily stats retrieved: ${stats.roundsPlayed} rounds played');

      print('🎮 Checking if can play more...');
      _canPlayMore = await _swipeMatchService.canPlayMore(
        _auth
            .currentUser!
            .uid, // This is correct - service expects userId internally
      );
      print('🎯 Can play more: $_canPlayMore');

      notifyListeners();
      print('📢 Listeners notified');
    } catch (e) {
      print('❌ Error in checkDailyLimit: $e');
      _errorMessage = 'Error checking daily limit: $e';
    }

    print('⏳ Setting loading to false');
    _setLoading(false);
    print('🏁 checkDailyLimit completed');
  }

  Future<void> startNewSession() async {
    if (_auth.currentUser == null) {
      _errorMessage = 'You must be logged in to play';
      notifyListeners();
      return;
    }

    if (!_canPlayMore) {
      _errorMessage = 'Daily limit reached. Try again tomorrow!';
      notifyListeners();
      return;
    }

    _setLoading(true);
    _errorMessage = null;
    _gameJustCompleted = false; // Reset completion flag at the start

    try {
      print('🎮 Starting new session with difficulty: $_selectedDifficulty');
      final session = await _swipeMatchService.createSession(
        _auth.currentUser!.uid,
        _selectedDifficulty,
      );
      _currentSession = session;
      print(
        '✅ Session created: ${session.id} with ${session.questionIds.length} questions',
      );

      // Load questions for this session - use the same method as session creation
      print(
        '🔍 Fetching random questions for difficulty: $_selectedDifficulty',
      );
      final questions = await _swipeMatchService.getRandomQuestions(
        _selectedDifficulty,
        SwipeMatchSettings.questionsPerRound[_selectedDifficulty]!,
      );
      print(
        '📚 Found ${questions.length} random questions for difficulty $_selectedDifficulty',
      );

      // Use the randomly selected questions directly (they're already filtered in the service)
      _currentQuestions = questions;
      print(
        '🎯 DEBUG: Using random questions directly - _currentQuestions.length=${_currentQuestions.length}',
      );
      print(
        '🎯 DEBUG: Question details: ${_currentQuestions.map((q) => q.id).toList()}',
      );
      print(
        '🎯 DEBUG: Expected 10 questions for normal mode, got ${_currentQuestions.length}',
      );

      if (_currentQuestions.isEmpty) {
        _errorMessage =
            'No questions available for ${_selectedDifficulty.name} difficulty';
        print('❌ No questions found!');
        _setLoading(false);
        return; // Exit early if no questions
      }

      _currentQuestionIndex = 0;
      _userAnswers.clear(); // Clear previous answers
      print('🔄 Cleared previous user answers');

      // Update session with actual question count if different from expected
      if (_currentQuestions.length != session.totalQuestions) {
        print(
          '⚠️ Updating session question count from ${session.totalQuestions} to ${_currentQuestions.length}',
        );
        // Note: We would need to update the session in Firestore if we want to persist this change
      }

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error starting session: $e';
      print('❌ Error in startNewSession: $e');
    }

    _setLoading(false);
  }

  Future<void> submitSwipe(SwipeDirection direction) async {
    if (_currentSession == null || currentQuestion == null) return;

    _errorMessage = null;

    try {
      print(
        '🎯 Submitting swipe: $direction for question ${currentQuestion!.id}',
      );

      // Track user answer
      _userAnswers.add(direction);
      print(
        '📝 Tracked user answer: $direction (total: ${_userAnswers.length})',
      );

      await _swipeMatchService.submitAnswer(
        _currentSession!.id,
        currentQuestion!.id,
        direction,
      );

      // Update session data
      _currentSession = await _swipeMatchService.getSession(
        _currentSession!.id,
      );
      print(
        '✅ Session updated: score=${_currentSession!.score}, completed=${_currentSession!.isCompleted}',
      );

      // Move to next question only if we have more questions available
      if (_currentQuestionIndex < _currentQuestions.length - 1) {
        _currentQuestionIndex++;
        print(
          '📈 Moving to question index $_currentQuestionIndex of ${_currentQuestions.length}',
        );
      } else {
        print('🏁 No more questions available, staying at last index');
      }

      // Check if session is complete
      if (_currentSession!.isCompleted) {
        print('🏁 Session completed! Checking daily limit...');
        _gameJustCompleted = true; // Set flag when game completes
        await checkDailyLimit(); // Update daily stats

        // Sync game results to profile statistics
        try {
          final gameProvider = GameProvider();

          // Calculate game statistics using dynamic points from service
          final swipeMatchService = SwipeMatchService();
          DocumentSnapshot settingsDoc = await swipeMatchService.firestore
              .collection('settings')
              .doc('points_settings')
              .get();

          int pointsPerCorrect;
          if (settingsDoc.exists) {
            Map data = settingsDoc.data() as Map<String, dynamic>;
            switch (_selectedDifficulty) {
              case Difficulty.easy:
                pointsPerCorrect =
                    data['easy'] ??
                    SwipeMatchSettings.pointsPerCorrectAnswer[Difficulty.easy]!;
                break;
              case Difficulty.normal:
                pointsPerCorrect =
                    data['normal'] ??
                    SwipeMatchSettings.pointsPerCorrectAnswer[Difficulty
                        .normal]!;
                break;
              case Difficulty.difficult:
                pointsPerCorrect =
                    data['difficult'] ??
                    SwipeMatchSettings.pointsPerCorrectAnswer[Difficulty
                        .difficult]!;
                break;
            }
          } else {
            pointsPerCorrect =
                SwipeMatchSettings.pointsPerCorrectAnswer[_selectedDifficulty]!;
          }

          int totalScore = correctAnswers * pointsPerCorrect;
          double accuracy = totalQuestions > 0
              ? (correctAnswers / totalQuestions * 100).roundToDouble()
              : 0.0;
          int streak = _userAnswers.length >= 3 ? _userAnswers.length : 0;

          // Update game statistics using public method
          await gameProvider.updateGameStats(
            totalScore: totalScore,
            accuracy: accuracy,
            streak: streak,
          );

          print('✅ Game score synced to profile');
        } catch (e) {
          print('❌ Error syncing game score: $e');
        }
      } else {
        print('🔄 Session not completed yet, continuing...');
      }

      notifyListeners();
    } catch (e) {
      print('❌ Error submitting answer: $e');
      _errorMessage = 'Error submitting answer: $e';
      notifyListeners();
    }
  }

  Future<void> addQuestion(TriviaQuestion question) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      await _swipeMatchService.addTriviaQuestion(question);
    } catch (e) {
      _errorMessage = 'Error adding question: $e';
    }

    _setLoading(false);
  }

  Future<void> updateQuestion(TriviaQuestion question) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      await _swipeMatchService.updateTriviaQuestion(question);
    } catch (e) {
      _errorMessage = 'Error updating question: $e';
    }

    _setLoading(false);
  }

  Future<void> deleteQuestion(String questionId) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      await _swipeMatchService.deleteTriviaQuestion(questionId);
    } catch (e) {
      _errorMessage = 'Error deleting question: $e';
    }

    _setLoading(false);
  }

  void resetSession() {
    _currentSession = null;
    _currentQuestions = [];
    _currentQuestionIndex = 0;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  // Helper methods for UI
  String get difficultyText {
    switch (_selectedDifficulty) {
      case Difficulty.easy:
        return 'Easy (5 questions)';
      case Difficulty.normal:
        return 'Normal (10 questions)';
      case Difficulty.difficult:
        return 'Difficult (20 questions)';
    }
  }

  String get difficultyDescription {
    switch (_selectedDifficulty) {
      case Difficulty.easy:
        return 'Basic ORV knowledge - main characters and simple facts';
      case Difficulty.normal:
        return 'Detailed knowledge - plot developments and abilities';
      case Difficulty.difficult:
        return 'Expert knowledge - minor characters and advanced lore';
    }
  }

  int get pointsPerCorrectAnswer {
    // Get dynamic points from settings or fall back to defaults
    switch (_selectedDifficulty) {
      case Difficulty.easy:
        return SwipeMatchSettings.pointsPerCorrectAnswer[Difficulty.easy] ?? 2;
      case Difficulty.normal:
        return SwipeMatchSettings.pointsPerCorrectAnswer[Difficulty.normal] ??
            3;
      case Difficulty.difficult:
        return SwipeMatchSettings.pointsPerCorrectAnswer[Difficulty
                .difficult] ??
            4;
    }
  }

  int get maxPointsPerRound {
    return SwipeMatchSettings.maxPointsPerRound[_selectedDifficulty] ?? 10;
  }

  String get remainingRoundsText {
    if (_dailyStats == null)
      return '${DailySwipeStats.maxDailyRounds} rounds remaining';
    final remaining =
        DailySwipeStats.maxDailyRounds - _dailyStats!.roundsPlayed;
    return '$remaining round${remaining == 1 ? '' : 's'} remaining today';
  }
}
