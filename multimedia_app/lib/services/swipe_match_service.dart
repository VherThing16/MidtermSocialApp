import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'dart:math';
import '../models/swipe_match_models.dart';
import '../services/level_service.dart';
import '../data/sample_trivia_questions.dart';

class SwipeMatchService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final LevelService _levelService = LevelService();

  // Public getter to access Firestore instance
  FirebaseFirestore get firestore => _firestore;

  Future<List<TriviaQuestion>> getQuestionsByDifficulty(
    Difficulty difficulty,
  ) async {
    try {
      debugPrint(
        '🎲 DEBUG: getQuestionsByDifficulty called with difficulty=$difficulty',
      );

      // Get custom questions from Firestore
      List<TriviaQuestion> customQuestions = [];
      try {
        QuerySnapshot customSnapshot = await _firestore
            .collection('custom_trivia_questions')
            .where('difficulty', isEqualTo: difficulty.name)
            .where('isActive', isEqualTo: true)
            .get();

        customQuestions = customSnapshot.docs
            .map((doc) => TriviaQuestion.fromFirestore(doc))
            .toList();
      } catch (e) {
        debugPrint('⚠️ Error loading custom questions: $e');
      }

      // Get hardcoded questions
      List<TriviaQuestion> hardcodedQuestions;
      switch (difficulty) {
        case Difficulty.easy:
          hardcodedQuestions = SampleTriviaQuestions.getEasyQuestions();
          debugPrint(
            '🎲 DEBUG: Easy questions loaded: ${hardcodedQuestions.length}',
          );
          break;
        case Difficulty.normal:
          hardcodedQuestions = SampleTriviaQuestions.getNormalQuestions();
          debugPrint(
            '🎲 DEBUG: Normal questions loaded: ${hardcodedQuestions.length}',
          );
          break;
        case Difficulty.difficult:
          hardcodedQuestions = SampleTriviaQuestions.getDifficultQuestions();
          debugPrint(
            '🎲 DEBUG: Difficult questions loaded: ${hardcodedQuestions.length}',
          );
          break;
      }

      // Combine custom and hardcoded questions
      List<TriviaQuestion> allQuestions = [
        ...customQuestions,
        ...hardcodedQuestions,
      ];

      // Return only active questions
      final activeQuestions = allQuestions.where((q) => q.isActive).toList();
      debugPrint(
        '🎲 DEBUG: After filtering active questions: ${activeQuestions.length} (${customQuestions.length} custom + ${hardcodedQuestions.length} hardcoded)',
      );

      // Debug: Print first few questions to verify they're being loaded correctly
      if (difficulty == Difficulty.difficult) {
        debugPrint('🎲 DEBUG: First 3 difficult questions:');
        for (
          int i = 0;
          i < (activeQuestions.length < 3 ? activeQuestions.length : 3);
          i++
        ) {
          debugPrint(
            '  - ${activeQuestions[i].id}: ${activeQuestions[i].statement.substring(0, 50)}...',
          );
        }
      }

      return activeQuestions;
    } catch (e) {
      throw Exception('Error fetching questions: $e');
    }
  }

  Future<List<TriviaQuestion>> getRandomQuestions(
    Difficulty difficulty,
    int count,
  ) async {
    debugPrint(
      '🎲 DEBUG: getRandomQuestions called with difficulty=$difficulty, count=$count',
    );
    List<TriviaQuestion> allQuestions = await getQuestionsByDifficulty(
      difficulty,
    );
    debugPrint(
      '🎲 DEBUG: getQuestionsByDifficulty returned ${allQuestions.length} questions',
    );

    if (allQuestions.isEmpty) {
      throw Exception('No questions available for $difficulty difficulty');
    }

    if (allQuestions.length < count) {
      debugPrint(
        '❌ DEBUG: INSUFFICIENT QUESTIONS - Available: ${allQuestions.length}, Requested: $count',
      );
      throw Exception(
        'Not enough questions for $difficulty difficulty. Available: ${allQuestions.length}, Requested: $count',
      );
    }

    debugPrint(
      '✅ DEBUG: SUFFICIENT QUESTIONS - Available: ${allQuestions.length}, Requested: $count',
    );

    allQuestions.shuffle(Random());
    debugPrint('🎲 DEBUG: Total questions available: ${allQuestions.length}');
    debugPrint(
      '🎲 DEBUG: Taking first $count questions from ${allQuestions.length} available',
    );
    debugPrint(
      '🎲 DEBUG: Question IDs being taken: ${allQuestions.take(count).map((q) => q.id).toList()}',
    );
    try {
      return allQuestions.take(count).toList();
    } catch (e) {
      debugPrint('❌ ERROR in take operation: $e');
      throw Exception('Error selecting questions: $e');
    }
  }

  Future<SwipeMatchSession> createSession(
    String userId,
    Difficulty difficulty,
  ) async {
    try {
      final questionCount = SwipeMatchSettings.questionsPerRound[difficulty]!;
      final questions = await getRandomQuestions(difficulty, questionCount);

      final session = SwipeMatchSession(
        id: _firestore.collection('swipe_match_sessions').doc().id,
        userId: userId,
        difficulty: difficulty,
        questionIds: questions.map((q) => q.id).toList(),
        answers: [],
        startedAt: Timestamp.now(),
        totalQuestions: questionCount,
      );

      await _firestore
          .collection('swipe_match_sessions')
          .doc(session.id)
          .set(session.toMap());

      return session;
    } catch (e) {
      throw Exception('Error creating session: $e');
    }
  }

  Future<SwipeMatchSession> getSession(String sessionId) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('swipe_match_sessions')
          .doc(sessionId)
          .get();

      if (!doc.exists) {
        throw Exception('Session not found');
      }

      return SwipeMatchSession.fromFirestore(doc);
    } catch (e) {
      throw Exception('Error fetching session: $e');
    }
  }

  Future<void> submitAnswer(
    String sessionId,
    String questionId,
    SwipeDirection userSwipe,
  ) async {
    try {
      final session = await getSession(sessionId);

      // Get custom questions from Firestore
      List<TriviaQuestion> customQuestions = [];
      try {
        QuerySnapshot customSnapshot = await _firestore
            .collection('custom_trivia_questions')
            .where('isActive', isEqualTo: true)
            .get();

        customQuestions = customSnapshot.docs
            .map((doc) => TriviaQuestion.fromFirestore(doc))
            .toList();
      } catch (e) {
        debugPrint('⚠️ Error loading custom questions: $e');
      }

      // Use custom questions + hardcoded questions
      final allQuestions = [
        ...customQuestions,
        ...SampleTriviaQuestions.getEasyQuestions(),
        ...SampleTriviaQuestions.getNormalQuestions(),
        ...SampleTriviaQuestions.getDifficultQuestions(),
      ];

      final question = allQuestions.firstWhere(
        (q) => q.id == questionId,
        orElse: () => throw Exception('Question not found'),
      );

      final correctSwipe = question.isCorrect
          ? SwipeDirection.right
          : SwipeDirection.left;
      final isCorrect = userSwipe == correctSwipe;

      final answer = SwipeAnswer(
        questionId: questionId,
        userSwipe: userSwipe,
        isCorrect: isCorrect,
        answeredAt: Timestamp.now(),
      );

      final updatedAnswers = List<SwipeAnswer>.from(session.answers)
        ..add(answer);
      final newScore = updatedAnswers.where((a) => a.isCorrect).length;

      final isCompleted = updatedAnswers.length >= session.totalQuestions;
      final completedAt = isCompleted ? Timestamp.now() : session.completedAt;

      await _firestore
          .collection('swipe_match_sessions')
          .doc(sessionId)
          .update({
            'answers': updatedAnswers.map((a) => a.toMap()).toList(),
            'score': newScore,
            'isCompleted': isCompleted,
            'completedAt': completedAt,
            'difficulty': session.difficulty.name,
          });

      if (isCompleted) {
        try {
          debugPrint('🏆 Awarding points to user: ${session.userId}');
          await _awardPoints(session.userId, session.difficulty, newScore);
          debugPrint('✅ Points awarded successfully');
        } catch (e) {
          debugPrint('⚠️ Points awarding failed: $e');
          // Continue with daily stats update even if points fail
        }
        await _updateDailyStats(session.userId, session.difficulty);
      }
    } catch (e) {
      throw Exception('Error submitting answer: $e');
    }
  }

  Future<void> _awardPoints(
    String userId,
    Difficulty difficulty,
    int correctAnswers,
  ) async {
    // Get dynamic points settings
    DocumentSnapshot settingsDoc = await _firestore
        .collection('settings')
        .doc('points_settings')
        .get();

    int pointsPerCorrect;
    if (settingsDoc.exists) {
      Map data = settingsDoc.data() as Map<String, dynamic>;
      switch (difficulty) {
        case Difficulty.easy:
          pointsPerCorrect =
              data['easy'] ??
              SwipeMatchSettings.pointsPerCorrectAnswer[Difficulty.easy]!;
          break;
        case Difficulty.normal:
          pointsPerCorrect =
              data['normal'] ??
              SwipeMatchSettings.pointsPerCorrectAnswer[Difficulty.normal]!;
          break;
        case Difficulty.difficult:
          pointsPerCorrect =
              data['difficult'] ??
              SwipeMatchSettings.pointsPerCorrectAnswer[Difficulty.difficult]!;
          break;
      }
    } else {
      pointsPerCorrect = SwipeMatchSettings.pointsPerCorrectAnswer[difficulty]!;
    }

    final totalPoints = correctAnswers * pointsPerCorrect;

    if (totalPoints > 0) {
      await _levelService.awardPoints(
        userId,
        totalPoints,
        reason: 'Swipe Match Game - ${difficulty.name} difficulty',
      );
    }
  }

  Future<void> _updateDailyStats(String userId, Difficulty difficulty) async {
    final today = DateTime.now();
    final todayTimestamp = Timestamp.fromDate(
      DateTime(today.year, today.month, today.day),
    );
    final docId = '${userId}_${todayTimestamp.millisecondsSinceEpoch}';

    final docRef = _firestore.collection('daily_swipe_stats').doc(docId);

    final docSnapshot = await docRef.get();

    if (docSnapshot.exists) {
      final stats = DailySwipeStats.fromFirestore(docSnapshot);
      final updatedRounds = (stats.roundsByDifficulty[difficulty] ?? 0) + 1;
      final updatedRoundsByDifficulty = Map<String, int>.from(
        stats.roundsByDifficulty.map((key, value) => MapEntry(key.name, value)),
      )..[difficulty.name] = updatedRounds;

      await docRef.update({
        'roundsPlayed': stats.roundsPlayed + 1,
        'roundsByDifficulty': updatedRoundsByDifficulty,
        'userId': userId,
      });
    } else {
      final stats = DailySwipeStats(
        userId: userId,
        date: todayTimestamp,
        roundsPlayed: 1,
        roundsByDifficulty: Map<Difficulty, int>.from({difficulty: 1}),
      );

      await docRef.set(stats.toMap());
    }
  }

  Future<DailySwipeStats> getDailyStats(String userId) async {
    try {
      final today = DateTime.now();
      final todayTimestamp = Timestamp.fromDate(
        DateTime(today.year, today.month, today.day),
      );
      final docId = '${userId}_${todayTimestamp.millisecondsSinceEpoch}';

      DocumentSnapshot doc = await _firestore
          .collection('daily_swipe_stats')
          .doc(docId)
          .get();

      if (doc.exists) {
        return DailySwipeStats.fromFirestore(doc);
      } else {
        return DailySwipeStats(
          userId: userId,
          date: todayTimestamp,
          roundsByDifficulty: {},
        );
      }
    } catch (e) {
      throw Exception('Error fetching daily stats: $e');
    }
  }

  Future<bool> canPlayMore(String userId) async {
    try {
      final dailyStats = await getDailyStats(userId);
      return dailyStats.canPlayMore;
    } catch (e) {
      return true;
    }
  }

  Future<List<SwipeMatchSession>> getUserSessions(
    String userId, {
    int limit = 10,
  }) async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('swipe_match_sessions')
          .where('userId', isEqualTo: userId)
          .orderBy('startedAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => SwipeMatchSession.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Error fetching user sessions: $e');
    }
  }

  Future<Map<Difficulty, int>> getUserStats(String userId) async {
    try {
      final sessions = await getUserSessions(userId, limit: 100);

      Map<Difficulty, int> userStats = {};

      for (Difficulty difficulty in Difficulty.values) {
        userStats[difficulty] = 0;
      }

      for (final session in sessions) {
        if (session.isCompleted) {
          userStats[session.difficulty] =
              (userStats[session.difficulty] ?? 0) + session.score;
        }
      }

      return userStats;
    } catch (e) {
      throw Exception('Error fetching user stats: $e');
    }
  }

  Future<void> addTriviaQuestion(TriviaQuestion question) async {
    // No-op since we're using hardcoded questions
    debugPrint('Question addition not supported with hardcoded questions');
  }

  Future<void> updateTriviaQuestion(TriviaQuestion question) async {
    // No-op since we're using hardcoded questions
    debugPrint('Question update not supported with hardcoded questions');
  }

  Future<void> deleteTriviaQuestion(String questionId) async {
    // No-op since we're using hardcoded questions
    debugPrint('Question deletion not supported with hardcoded questions');
  }

  Future<List<TriviaQuestion>> getAllQuestions() async {
    try {
      // Return all hardcoded questions
      return [
        ...SampleTriviaQuestions.getEasyQuestions(),
        ...SampleTriviaQuestions.getNormalQuestions(),
        ...SampleTriviaQuestions.getDifficultQuestions(),
      ];
    } catch (e) {
      throw Exception('Error fetching all questions: $e');
    }
  }
}
