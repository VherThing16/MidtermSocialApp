import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/swipe_match_models.dart';
import '../../providers/swipe_match_provider.dart';
import '../../providers/auth_provider.dart';
import 'game_selection_screen.dart';

class SwipeMatchResultsScreen extends StatelessWidget {
  final int score;
  final int totalQuestions;
  final double accuracy;
  final int pointsEarned;
  final Difficulty difficulty;
  final List<TriviaQuestion> questions;
  final List<SwipeDirection> userAnswers;

  const SwipeMatchResultsScreen({
    super.key,
    required this.score,
    required this.totalQuestions,
    required this.accuracy,
    required this.pointsEarned,
    required this.difficulty,
    required this.questions,
    required this.userAnswers,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('${_getDifficultyTitle()} Results'),
        backgroundColor: theme.appBarTheme.backgroundColor,
        foregroundColor:
            theme.appBarTheme.foregroundColor ?? theme.primaryColor,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Results Summary Card
            _buildResultsSummary(theme),
            const SizedBox(height: 24),

            // Questions Review Section
            Text(
              'Question Review',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color:
                    theme.textTheme.headlineSmall?.color ?? theme.primaryColor,
              ),
            ),
            const SizedBox(height: 16),

            // Questions List
            ...List.generate(
              // Use the smaller of questions or userAnswers length to prevent index out of bounds
              questions.length < userAnswers.length
                  ? questions.length
                  : userAnswers.length,
              (index) {
                return _buildQuestionReview(context, index, theme);
              },
            ),

            const SizedBox(height: 32),

            // Action Buttons
            _buildActionButtons(context, theme),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsSummary(ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.primaryColor.withValues(alpha: 0.1),
            theme.primaryColor.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.primaryColor.withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: Column(
        children: [
          // Performance Icon
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.primaryColor.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(_getResultsIcon(), size: 48, color: _getResultsColor()),
          ),
          const SizedBox(height: 16),

          // Title
          Text(
            'Round Complete!',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color:
                  theme.textTheme.headlineMedium?.color ?? theme.primaryColor,
            ),
          ),
          const SizedBox(height: 24),

          // Stats Grid
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  'Score',
                  '$score/$totalQuestions',
                  Icons.quiz,
                  theme,
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  'Accuracy',
                  '${(accuracy * 100).toStringAsFixed(1)}%',
                  Icons.gps_fixed,
                  theme,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  'Points',
                  '+$pointsEarned',
                  Icons.emoji_events,
                  theme,
                  isPoints: true,
                ),
              ),
              Expanded(
                child: _buildStatItem(
                  'Difficulty',
                  _getDifficultyTitle(),
                  Icons.trending_up,
                  theme,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    IconData icon,
    ThemeData theme, {
    bool isPoints = false,
  }) {
    return Column(
      children: [
        Icon(
          icon,
          size: 24,
          color: theme.textTheme.titleLarge?.color ?? theme.primaryColor,
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: isPoints
                ? Colors.green
                : (theme.textTheme.titleLarge?.color ?? theme.primaryColor),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionReview(
    BuildContext context,
    int index,
    ThemeData theme,
  ) {
    // Bounds checking to prevent RangeError
    if (index >= questions.length || index >= userAnswers.length) {
      print(
        '❌ ERROR: Index $index out of bounds. Questions length: ${questions.length}, UserAnswers length: ${userAnswers.length}',
      );
      return const SizedBox.shrink(); // Return empty widget if out of bounds
    }

    final question = questions[index];
    final userAnswer = userAnswers[index];
    final isCorrect =
        question.isCorrect == (userAnswer == SwipeDirection.right);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCorrect
              ? Colors.green.withValues(alpha: 0.3)
              : Colors.red.withValues(alpha: 0.3),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: isCorrect ? Colors.green : Colors.red,
          child: Icon(
            isCorrect ? Icons.check : Icons.close,
            color: Colors.white,
            size: 20,
          ),
        ),
        title: Text(
          'Question ${index + 1}',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.textTheme.titleMedium?.color,
          ),
        ),
        subtitle: Text(
          isCorrect ? 'Correct' : 'Incorrect',
          style: theme.textTheme.bodySmall?.copyWith(
            color: isCorrect ? Colors.green : Colors.red,
            fontWeight: FontWeight.w600,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Question
                Text(
                  'Statement:',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.textTheme.bodyMedium?.color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  question.statement,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.textTheme.bodyMedium?.color,
                  ),
                ),
                const SizedBox(height: 12),

                // Your Answer
                Text(
                  'Your Answer:',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.textTheme.bodyMedium?.color,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      userAnswer == SwipeDirection.right
                          ? Icons.check_circle
                          : Icons.cancel,
                      color: userAnswer == SwipeDirection.right
                          ? Colors.green
                          : Colors.red,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      userAnswer == SwipeDirection.right ? 'TRUE' : 'FALSE',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: userAnswer == SwipeDirection.right
                            ? Colors.green
                            : Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Correct Answer
                if (!isCorrect) ...[
                  Text(
                    'Correct Answer:',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        question.isCorrect ? Icons.check_circle : Icons.cancel,
                        color: question.isCorrect ? Colors.green : Colors.red,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        question.isCorrect ? 'TRUE' : 'FALSE',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: question.isCorrect ? Colors.green : Colors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],

                // Explanation
                Text(
                  'Explanation:',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  question.explanation,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, ThemeData theme) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () async {
              // Refresh user data before playing again
              try {
                final authProvider = context.read<AuthProvider>();
                await authProvider.refreshUserData();
                print('✅ User data refreshed before playing again');
              } catch (e) {
                print('⚠️ Failed to refresh user data: $e');
              }

              // Start new game
              final swipeProvider = context.read<SwipeMatchProvider>();
              await swipeProvider.startNewSession();

              // Navigate back to game screen
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            },
            icon: const Icon(Icons.play_arrow),
            label: const Text('Play Again'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: theme.brightness == Brightness.dark
                  ? Colors.white.withValues(alpha: 0.9)
                  : theme.primaryColor,
              foregroundColor: theme.brightness == Brightness.dark
                  ? theme.primaryColor
                  : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              // Start a new round with same difficulty
              final swipeProvider = context.read<SwipeMatchProvider>();
              swipeProvider.resetSession();

              // Navigate to game selection screen to start new round
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (context) => const GameSelectionScreen(),
                ),
              );
            },
            icon: const Icon(Icons.home),
            label: const Text('Back to Menu'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(color: theme.primaryColor),
              foregroundColor: theme.primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _getDifficultyTitle() {
    switch (difficulty) {
      case Difficulty.easy:
        return 'Easy';
      case Difficulty.normal:
        return 'Normal';
      case Difficulty.difficult:
        return 'Difficult';
    }
  }

  IconData _getResultsIcon() {
    if (accuracy >= 0.8) return Icons.emoji_events;
    if (accuracy >= 0.6) return Icons.thumb_up;
    return Icons.sentiment_neutral;
  }

  Color _getResultsColor() {
    if (accuracy >= 0.8) return Colors.amber;
    if (accuracy >= 0.6) return Colors.blue;
    return Colors.grey;
  }
}
