import 'package:flutter/foundation.dart';
import '../data/sample_trivia_questions.dart';

/// Debug function to check Firestore questions (now unused since we use hardcoded questions)
Future<void> debugFirestoreQuestions() async {
  debugPrint(
    '\n🔍 DEBUG: Using hardcoded questions - Firestore check not needed',
  );
  debugPrint(
    '📚 Total hardcoded questions: ${SampleTriviaQuestions.getAllQuestions().length}',
  );
  debugPrint('   Easy: ${SampleTriviaQuestions.getEasyQuestions().length}');
  debugPrint('   Normal: ${SampleTriviaQuestions.getNormalQuestions().length}');
  debugPrint(
    '   Difficult: ${SampleTriviaQuestions.getDifficultQuestions().length}',
  );
}

/// Force seed all questions (now disabled since we use hardcoded questions)
Future<void> forceSeedQuestions() async {
  debugPrint('\n🔄 FORCE SEED: Not needed - using hardcoded questions');
  debugPrint(
    '📚 Total hardcoded questions: ${SampleTriviaQuestions.getAllQuestions().length}',
  );
}
