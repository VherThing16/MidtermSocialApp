import 'package:cloud_firestore/cloud_firestore.dart';

enum Difficulty { easy, normal, difficult }

enum SwipeDirection { left, right }

class TriviaQuestion {
  final String id;
  final String statement;
  final bool isCorrect;
  final String explanation;
  final Difficulty difficulty;
  final String category;
  final Timestamp createdAt;
  final bool isActive;
  final String? createdBy;

  TriviaQuestion({
    required this.id,
    required this.statement,
    required this.isCorrect,
    required this.explanation,
    required this.difficulty,
    required this.category,
    required this.createdAt,
    this.isActive = true,
    this.createdBy,
  });

  factory TriviaQuestion.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return TriviaQuestion(
      id: doc.id,
      statement: data['statement'] ?? '',
      isCorrect: data['isCorrect'] ?? false,
      explanation: data['explanation'] ?? '',
      difficulty: _parseDifficulty(data['difficulty']),
      category: data['category'] ?? 'General',
      createdAt: data['createdAt'] ?? Timestamp.now(),
      isActive: data['isActive'] ?? true,
      createdBy: data['createdBy'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'statement': statement,
      'isCorrect': isCorrect,
      'explanation': explanation,
      'difficulty': difficulty.name,
      'category': category,
      'createdAt': createdAt,
      'isActive': isActive,
      'createdBy': createdBy,
    };
  }

  static Difficulty _parseDifficulty(String? difficulty) {
    switch (difficulty) {
      case 'easy':
        return Difficulty.easy;
      case 'normal':
        return Difficulty.normal;
      case 'difficult':
        return Difficulty.difficult;
      default:
        return Difficulty.easy;
    }
  }

  TriviaQuestion copyWith({
    String? id,
    String? statement,
    bool? isCorrect,
    String? explanation,
    Difficulty? difficulty,
    String? category,
    Timestamp? createdAt,
    bool? isActive,
    String? createdBy,
  }) {
    return TriviaQuestion(
      id: id ?? this.id,
      statement: statement ?? this.statement,
      isCorrect: isCorrect ?? this.isCorrect,
      explanation: explanation ?? this.explanation,
      difficulty: difficulty ?? this.difficulty,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
      createdBy: createdBy ?? this.createdBy,
    );
  }
}

class SwipeMatchSession {
  final String id;
  final String userId;
  final Difficulty difficulty;
  final List<String> questionIds;
  final List<SwipeAnswer> answers;
  final Timestamp startedAt;
  final Timestamp? completedAt;
  final int score;
  final int totalQuestions;
  final bool isCompleted;

  SwipeMatchSession({
    required this.id,
    required this.userId,
    required this.difficulty,
    required this.questionIds,
    required this.answers,
    required this.startedAt,
    this.completedAt,
    this.score = 0,
    required this.totalQuestions,
    this.isCompleted = false,
  });

  factory SwipeMatchSession.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    List<SwipeAnswer> answers =
        (data['answers'] as List<dynamic>?)
            ?.map((answer) => SwipeAnswer.fromMap(answer))
            .toList() ??
        [];

    return SwipeMatchSession(
      id: doc.id,
      userId: data['userId'] ?? '',
      difficulty: TriviaQuestion._parseDifficulty(data['difficulty']),
      questionIds: List<String>.from(data['questionIds'] ?? []),
      answers: answers,
      startedAt: data['startedAt'] ?? Timestamp.now(),
      completedAt: data['completedAt'],
      score: data['score'] ?? 0,
      totalQuestions: data['totalQuestions'] ?? 0,
      isCompleted: data['isCompleted'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'difficulty': difficulty.name,
      'questionIds': questionIds,
      'answers': answers.map((answer) => answer.toMap()).toList(),
      'startedAt': startedAt,
      'completedAt': completedAt,
      'score': score,
      'totalQuestions': totalQuestions,
      'isCompleted': isCompleted,
    };
  }

  double get accuracy => totalQuestions > 0 ? score / totalQuestions : 0.0;

  SwipeMatchSession copyWith({
    String? id,
    String? userId,
    Difficulty? difficulty,
    List<String>? questionIds,
    List<SwipeAnswer>? answers,
    Timestamp? startedAt,
    Timestamp? completedAt,
    int? score,
    int? totalQuestions,
    bool? isCompleted,
  }) {
    return SwipeMatchSession(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      difficulty: difficulty ?? this.difficulty,
      questionIds: questionIds ?? this.questionIds,
      answers: answers ?? this.answers,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      score: score ?? this.score,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

class SwipeAnswer {
  final String questionId;
  final SwipeDirection userSwipe;
  final bool isCorrect;
  final Timestamp answeredAt;

  SwipeAnswer({
    required this.questionId,
    required this.userSwipe,
    required this.isCorrect,
    required this.answeredAt,
  });

  factory SwipeAnswer.fromMap(Map<String, dynamic> data) {
    return SwipeAnswer(
      questionId: data['questionId'] ?? '',
      userSwipe: _parseSwipeDirection(data['userSwipe']),
      isCorrect: data['isCorrect'] ?? false,
      answeredAt: data['answeredAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'questionId': questionId,
      'userSwipe': userSwipe.name,
      'isCorrect': isCorrect,
      'answeredAt': answeredAt,
    };
  }

  static SwipeDirection _parseSwipeDirection(String? direction) {
    switch (direction) {
      case 'left':
        return SwipeDirection.left;
      case 'right':
        return SwipeDirection.right;
      default:
        return SwipeDirection.left;
    }
  }
}

class DailySwipeStats {
  final String userId;
  final Timestamp date;
  final int roundsPlayed;
  final int totalScore;
  final Map<Difficulty, int> roundsByDifficulty;

  DailySwipeStats({
    required this.userId,
    required this.date,
    this.roundsPlayed = 0,
    this.totalScore = 0,
    required this.roundsByDifficulty,
  });

  factory DailySwipeStats.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    Map<Difficulty, int> roundsByDifficulty = {};

    if (data['roundsByDifficulty'] != null) {
      Map<String, dynamic> difficultyData = data['roundsByDifficulty'];
      for (String key in difficultyData.keys) {
        roundsByDifficulty[TriviaQuestion._parseDifficulty(key)] =
            difficultyData[key] ?? 0;
      }
    }

    return DailySwipeStats(
      userId: data['userId'] ?? '',
      date: data['date'] ?? Timestamp.now(),
      roundsPlayed: data['roundsPlayed'] ?? 0,
      totalScore: data['totalScore'] ?? 0,
      roundsByDifficulty: roundsByDifficulty,
    );
  }

  Map<String, dynamic> toMap() {
    Map<String, int> difficultyData = {};
    for (Difficulty difficulty in roundsByDifficulty.keys) {
      difficultyData[difficulty.name] = roundsByDifficulty[difficulty] ?? 0;
    }

    return {
      'userId': userId,
      'date': date,
      'roundsPlayed': roundsPlayed,
      'totalScore': totalScore,
      'roundsByDifficulty': difficultyData,
    };
  }

  static const int maxDailyRounds = 10;

  bool get canPlayMore => roundsPlayed < maxDailyRounds;

  DailySwipeStats copyWith({
    String? userId,
    Timestamp? date,
    int? roundsPlayed,
    int? totalScore,
    Map<Difficulty, int>? roundsByDifficulty,
  }) {
    return DailySwipeStats(
      userId: userId ?? this.userId,
      date: date ?? this.date,
      roundsPlayed: roundsPlayed ?? this.roundsPlayed,
      totalScore: totalScore ?? this.totalScore,
      roundsByDifficulty: roundsByDifficulty ?? this.roundsByDifficulty,
    );
  }
}

class SwipeMatchSettings {
  static const Map<Difficulty, int> pointsPerCorrectAnswer = {
    Difficulty.easy: 2,
    Difficulty.normal: 3,
    Difficulty.difficult: 4,
  };

  static const Map<Difficulty, int> questionsPerRound = {
    Difficulty.easy: 5,
    Difficulty.normal: 10,
    Difficulty.difficult: 20,
  };

  static const Map<Difficulty, int> maxPointsPerRound = {
    Difficulty.easy: 10,
    Difficulty.normal: 30,
    Difficulty.difficult: 80,
  };
}
