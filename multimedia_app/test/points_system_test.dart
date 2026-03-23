import 'package:flutter_test/flutter_test.dart';
import 'package:starstream_app/services/level_service.dart';
import 'package:starstream_app/services/swipe_match_service.dart';
import 'package:starstream_app/models/swipe_match_models.dart';

void main() {
  group('Points System Tests', () {
    late LevelService levelService;
    late SwipeMatchService swipeMatchService;

    setUp(() {
      levelService = LevelService();
      swipeMatchService = SwipeMatchService();
    });

    test('LevelService awardPoints should work without errors', () async {
      // This is a smoke test to verify the points system doesn't crash
      try {
        // Use a test user ID
        const testUserId = 'test_user_123';

        // Test awarding points
        await levelService.awardPoints(testUserId, 10, reason: 'Test reward');

        // If we get here without exception, the points system works
        expect(true, isTrue);
      } catch (e) {
        fail('Points awarding failed: $e');
      }
    });

    test('SwipeMatchService createSession should work', () async {
      try {
        // Test creating a session which will eventually award points
        const testUserId = 'test_user_456';
        const difficulty = Difficulty.easy;

        // Create a session (this should work without errors)
        final session = await swipeMatchService.createSession(
          testUserId,
          difficulty,
        );

        expect(session, isNotNull);
        expect(session.userId, equals(testUserId));
        expect(session.difficulty, equals(difficulty));
      } catch (e) {
        fail('Session creation failed: $e');
      }
    });
  });
}
