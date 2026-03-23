import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/swipe_match_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/swipe_match_models.dart';
import 'swipe_match_results_screen.dart';

class GamePlayScreen extends StatelessWidget {
  final TriviaQuestion question;
  final int questionIndex;
  final int totalQuestions;
  final Function(SwipeDirection) onSwipe;
  final Animation<double> cardAnimation;
  final Animation<Offset> swipeAnimation;
  final Animation<double> fadeAnimation;

  const GamePlayScreen({
    super.key,
    required this.question,
    required this.questionIndex,
    required this.totalQuestions,
    required this.onSwipe,
    required this.cardAnimation,
    required this.swipeAnimation,
    required this.fadeAnimation,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return IntrinsicHeight(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Progress indicator
          LinearProgressIndicator(
            value: (questionIndex + 1) / totalQuestions,
            backgroundColor: theme.dividerColor,
            valueColor: AlwaysStoppedAnimation<Color>(theme.primaryColor),
          ),

          // Question counter
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Question ${questionIndex + 1} of $totalQuestions',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          // Question card
          Flexible(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: GestureDetector(
                onPanEnd: (details) {
                  // Determine swipe direction based on velocity
                  if (details.velocity.pixelsPerSecond.dx > 300) {
                    // Swiped right - TRUE
                    onSwipe(SwipeDirection.right);
                  } else if (details.velocity.pixelsPerSecond.dx < -300) {
                    // Swiped left - FALSE
                    onSwipe(SwipeDirection.left);
                  }
                },
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    cardAnimation,
                    swipeAnimation,
                    fadeAnimation,
                  ]),
                  builder: (context, child) {
                    return Transform.translate(
                      offset: swipeAnimation.value,
                      child: Opacity(
                        opacity: fadeAnimation.value,
                        child: Transform.scale(
                          scale: 1.0 - (cardAnimation.value * 0.05),
                          child: Card(
                            elevation: 8,
                            color: theme.brightness == Brightness.dark
                                ? Colors.white.withValues(alpha: 0.95)
                                : theme.cardColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.quiz,
                                    size: 48,
                                    color: theme.primaryColor,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    question.statement,
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 16),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.brightness == Brightness.dark
                                          ? Colors.white.withValues(alpha: 0.9)
                                          : theme.primaryColor.withValues(
                                              alpha: 0.15,
                                            ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      question.category,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: theme.primaryColor,
                                            fontWeight: FontWeight.w500,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          // Swipe instructions
          Flexible(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Swipe the card to answer!',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.brightness == Brightness.dark
                                  ? Colors.red.withValues(alpha: 0.2)
                                  : Colors.red.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.arrow_back,
                              color: Colors.red,
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'FALSE',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text('Swipe Left', style: theme.textTheme.bodySmall),
                        ],
                      ),
                      Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.brightness == Brightness.dark
                                  ? Colors.green.withValues(alpha: 0.2)
                                  : Colors.green.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.arrow_forward,
                              color: Colors.green,
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'TRUE',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text('Swipe Right', style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SwipeButton extends StatelessWidget {
  final SwipeDirection direction;
  final String text;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const SwipeButton({
    super.key,
    required this.direction,
    required this.text,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 64),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 4,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 32),
          const SizedBox(height: 8),
          Text(
            text,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            direction == SwipeDirection.left ? '← Swipe Left' : 'Swipe Right →',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class ResultsDialog extends StatelessWidget {
  final int score;
  final int totalQuestions;
  final double accuracy;
  final int pointsEarned;
  final Difficulty difficulty;

  const ResultsDialog({
    super.key,
    required this.score,
    required this.totalQuestions,
    required this.accuracy,
    required this.pointsEarned,
    required this.difficulty,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_getResultsIcon(), size: 64, color: _getResultsColor()),
            const SizedBox(height: 16),
            Text(
              'Round Complete!',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),

            // Score section
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    '$score/$totalQuestions',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.primaryColor,
                    ),
                  ),
                  Text(
                    'Questions Correct',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.primaryColor,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Stats rows
            _buildStatRow(
              'Accuracy',
              '${(accuracy * 100).toStringAsFixed(1)}%',
              theme,
            ),
            _buildStatRow(
              'Points Earned',
              '+$pointsEarned',
              theme,
              isPoints: true,
            ),
            _buildStatRow('Difficulty', _getDifficultyTitle(), theme),

            const SizedBox(height: 24),

            // Action buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.read<SwipeMatchProvider>().resetSession();
                  },
                  child: const Text('Close'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.read<SwipeMatchProvider>().startNewSession();
                  },
                  child: const Text('Play Again'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(
    String label,
    String value,
    ThemeData theme, {
    bool isPoints = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyMedium),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: isPoints ? Colors.green : null,
            ),
          ),
        ],
      ),
    );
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
}

class DifficultSwipeMatchScreen extends StatefulWidget {
  const DifficultSwipeMatchScreen({super.key});

  @override
  State<DifficultSwipeMatchScreen> createState() =>
      _DifficultSwipeMatchScreenState();
}

class _DifficultSwipeMatchScreenState extends State<DifficultSwipeMatchScreen>
    with TickerProviderStateMixin {
  late AnimationController _cardController;
  late AnimationController _swipeController;
  late Animation<double> _cardAnimation;
  late Animation<Offset> _swipeAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _cardController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _swipeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _cardAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _cardController, curve: Curves.easeInOut),
    );

    _swipeAnimation =
        Tween<Offset>(begin: Offset.zero, end: const Offset(1.5, 0.0)).animate(
          CurvedAnimation(
            parent: _swipeController,
            curve: Curves.easeInOutCubic,
          ),
        );

    _fadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _swipeController, curve: Curves.easeInOut),
    );
  }

  Future<void> _autoStartDifficultGame() async {
    print('🚀 _autoStartDifficultGame called');
    final provider = context.read<SwipeMatchProvider>();

    // No need to seed questions since we're using hardcoded data
    print('✅ Using hardcoded questions');

    // Set difficulty to difficult and start game
    print('🎮 Setting difficulty to difficult');
    provider.setDifficulty(Difficulty.difficult);
    print('📊 Checking daily limit...');
    await provider.checkDailyLimit();
    print('🔄 Daily limit check completed');

    // Auto-start the session if we can play
    if (provider.canPlayMore && !provider.hasActiveSession) {
      print('🎯 Auto-starting game session...');
      await provider.startNewSession();
      print('✅ Game session started');
    } else {
      print(
        '❌ Cannot start session: canPlayMore=${provider.canPlayMore}, hasActiveSession=${provider.hasActiveSession}',
      );
      if (provider.errorMessage != null) {
        print('❌ Error message: ${provider.errorMessage}');
      }
    }
  }

  @override
  void dispose() {
    _cardController.dispose();
    _swipeController.dispose();
    super.dispose();
  }

  Future<void> _handleSwipe(SwipeDirection direction) async {
    await _swipeController.forward();

    if (mounted) {
      await context.read<SwipeMatchProvider>().submitSwipe(direction);

      await _swipeController.reverse();

      // Reset animations to ensure clean state for next question
      _cardController.reset();
      _swipeController.reset();

      final provider = context.read<SwipeMatchProvider>();
      if (provider.hasActiveSession) {
        // Small delay to ensure state is settled before starting next animation
        await Future.delayed(const Duration(milliseconds: 50));
        _cardController.forward();
      }
    }
  }

  void _showResultsDialog() async {
    final provider = context.read<SwipeMatchProvider>();

    // Refresh user data to sync points with profile screen
    try {
      final authProvider = context.read<AuthProvider>();
      await authProvider.refreshUserData();
      print('✅ User data refreshed to sync points');
    } catch (e) {
      print('⚠️ Failed to refresh user data: $e');
      // Continue even if refresh fails
    }

    // Navigate to results screen instead of showing dialog
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => SwipeMatchResultsScreen(
            score: provider.correctAnswers,
            totalQuestions: provider.totalQuestions,
            accuracy: provider.accuracy,
            pointsEarned:
                provider.correctAnswers * provider.pointsPerCorrectAnswer,
            difficulty: Difficulty.difficult,
            questions: provider.currentQuestions,
            userAnswers: provider.userAnswers,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.read<SwipeMatchProvider>();

    print('🎨 Building DifficultSwipeMatchScreen');
    print(
      '📊 Provider state: isLoading=${provider.isLoading}, errorMessage=${provider.errorMessage}, canPlayMore=${provider.canPlayMore}, hasActiveSession=${provider.hasActiveSession}, currentQuestion=${provider.currentQuestion != null}',
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('ORV Swipe Match - Difficult'),
        backgroundColor: theme.appBarTheme.backgroundColor,
        foregroundColor:
            theme.appBarTheme.foregroundColor ?? theme.primaryColor,
        actions: [
          Consumer<SwipeMatchProvider>(
            builder: (context, provider, child) => Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Score: ${provider.correctAnswers}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    provider.remainingRoundsText,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight:
                MediaQuery.of(context).size.height -
                AppBar().preferredSize.height -
                MediaQuery.of(context).padding.top,
          ),
          child: Consumer<SwipeMatchProvider>(
            builder: (context, provider, child) {
              print(
                '🎯 Consumer builder called: isLoading=${provider.isLoading}, errorMessage=${provider.errorMessage}',
              );

              if (provider.isLoading) {
                print('⏳ Showing loading indicator');
                return const Center(child: CircularProgressIndicator());
              }

              if (provider.errorMessage != null) {
                print('❌ Showing error message: ${provider.errorMessage}');
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        provider.errorMessage!,
                        style: theme.textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          provider.clearError();
                          _autoStartDifficultGame();
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }

              if (!provider.canPlayMore) {
                print('🚫 Showing daily limit reached');
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.block,
                        size: 64,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Daily Limit Reached',
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Come back tomorrow to play again!',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                );
              }

              if (provider.gameJustCompleted) {
                print('🏁 Game just completed - showing results');
                // Game completed - show results screen
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _showResultsDialog();
                });
                return const Center(child: CircularProgressIndicator());
              }

              if (provider.currentQuestion == null) {
                print('❌ No current question - no active session');
                // No active session - show start game button
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.play_circle_outline,
                        size: 64,
                        color: theme.primaryColor,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Start Game',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: theme.primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          provider.startNewSession();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 16,
                          ),
                        ),
                        child: const Text('Start Difficult Game'),
                      ),
                    ],
                  ),
                );
              }

              if (!provider.hasActiveSession) {
                print('🔄 No active session - showing game selection');
                // Navigate back to game selection screen
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  Navigator.of(context).pop();
                });
                return const Center(child: CircularProgressIndicator());
              }

              print(
                '✅ Showing GamePlayScreen with question: ${provider.currentQuestion?.statement ?? 'NO QUESTION'}',
              );

              if (provider.currentQuestion == null) {
                print('❌ DEBUG: currentQuestion is null in GamePlayScreen!');
                print(
                  '❌ DEBUG: Question index: ${provider.currentQuestionIndex}',
                );
                print(
                  '❌ DEBUG: Total questions: ${provider.currentQuestions.length}',
                );
                return const Center(
                  child: Text(
                    'Error: No question available. Please go back and try again.',
                    textAlign: TextAlign.center,
                  ),
                );
              }

              print(
                '🎯 DEBUG: About to create GamePlayScreen with question ID: ${provider.currentQuestion!.id}',
              );
              try {
                return GamePlayScreen(
                  question: provider.currentQuestion!,
                  questionIndex: provider.currentQuestionIndex,
                  totalQuestions: provider
                      .currentQuestions
                      .length, // Use actual length instead of session total
                  onSwipe: _handleSwipe,
                  cardAnimation: _cardAnimation,
                  swipeAnimation: _swipeAnimation,
                  fadeAnimation: _fadeAnimation,
                );
              } catch (e) {
                print('❌ ERROR creating GamePlayScreen: $e');
                print('❌ Stack trace: ${StackTrace.current}');
                return Center(
                  child: Text(
                    'Error creating game screen: $e',
                    textAlign: TextAlign.center,
                  ),
                );
              }
            },
          ),
        ),
      ),
    );
  }
}
