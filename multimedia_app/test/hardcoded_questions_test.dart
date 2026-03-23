import 'package:flutter_test/flutter_test.dart';
import 'package:starstream_app/data/sample_trivia_questions.dart';
import 'package:starstream_app/models/swipe_match_models.dart';

void main() {
  group('SampleTriviaQuestions Tests', () {
    test('Should return correct number of easy questions', () {
      final easyQuestions = SampleTriviaQuestions.getEasyQuestions();
      expect(easyQuestions.length, 50); // Now 50 easy questions
    });

    test('Should return correct number of normal questions', () {
      final normalQuestions = SampleTriviaQuestions.getNormalQuestions();
      expect(normalQuestions.length, 50); // Now 50 normal questions
    });

    test('Should return correct number of difficult questions', () {
      final difficultQuestions = SampleTriviaQuestions.getDifficultQuestions();
      expect(difficultQuestions.length, 50); // Already 50 difficult questions
    });

    test('All easy questions should have easy difficulty', () {
      final easyQuestions = SampleTriviaQuestions.getEasyQuestions();
      for (final question in easyQuestions) {
        expect(question.difficulty, Difficulty.easy);
      }
    });

    test('All normal questions should have normal difficulty', () {
      final normalQuestions = SampleTriviaQuestions.getNormalQuestions();
      for (final question in normalQuestions) {
        expect(question.difficulty, Difficulty.normal);
      }
    });

    test('All difficult questions should have difficult difficulty', () {
      final difficultQuestions = SampleTriviaQuestions.getDifficultQuestions();
      for (final question in difficultQuestions) {
        expect(question.difficulty, Difficulty.difficult);
      }
    });

    test('Questions should have unique IDs', () {
      final allQuestions = SampleTriviaQuestions.getAllQuestions();
      final ids = allQuestions.map((q) => q.id).toList();
      final uniqueIds = ids.toSet();
      expect(uniqueIds.length, ids.length);
    });

    test('Questions should have non-empty statements', () {
      final allQuestions = SampleTriviaQuestions.getAllQuestions();
      for (final question in allQuestions) {
        expect(question.statement.isNotEmpty, true);
      }
    });

    test('Questions should have categories', () {
      final allQuestions = SampleTriviaQuestions.getAllQuestions();
      for (final question in allQuestions) {
        expect(question.category.isNotEmpty, true);
      }
    });

    test('Should return total of 150 questions', () {
      final allQuestions = SampleTriviaQuestions.getAllQuestions();
      expect(allQuestions.length, 150); // 50 + 50 + 50 = 150 total
    });
  });
}
