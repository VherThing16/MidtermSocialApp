import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/swipe_match_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/swipe_match_models.dart';
import 'easy_swipe_match_screen.dart';
import 'normal_swipe_match_screen.dart';
import 'difficult_swipe_match_screen.dart';

class GameSelectionScreen extends StatelessWidget {
  const GameSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authProvider = Provider.of<AuthProvider>(context);

    // Check if user is moderator
    if (authProvider.userModel?.isModerator == true) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('ORV Swipe Match'),
          backgroundColor: theme.appBarTheme.backgroundColor,
          foregroundColor:
              theme.appBarTheme.foregroundColor ?? theme.primaryColor,
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.admin_panel_settings,
                  size: 80,
                  color: theme.brightness == Brightness.dark
                      ? Colors.white.withValues(alpha: 0.8)
                      : theme.primaryColor.withValues(alpha: 0.6),
                ),
                const SizedBox(height: 24),
                Text(
                  'Moderator Access Only',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.brightness == Brightness.dark
                        ? Colors.white.withValues(alpha: 0.8)
                        : theme.primaryColor,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'As a moderator, you can edit and manage games but cannot play them.\nUse the Game Moderation screen in your profile to manage game content.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.textTheme.bodyLarge?.color?.withValues(
                      alpha: 0.8,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('ORV Swipe Match'),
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
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Choose Difficulty',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.primaryColor,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Test your knowledge of ORV with questions tailored to your skill level!',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.textTheme.bodyLarge?.color?.withValues(
                    alpha: 0.8,
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Difficulty Cards
              _buildDifficultyCard(
                context,
                difficulty: Difficulty.easy,
                title: 'Easy',
                description:
                    'Perfect for beginners! Basic ORV questions about main characters and plot.',
                color: Colors.green,
                icon: Icons.school,
                onTap: () => _navigateToGame(context, Difficulty.easy),
              ),

              const SizedBox(height: 16),

              _buildDifficultyCard(
                context,
                difficulty: Difficulty.normal,
                title: 'Normal',
                description:
                    'For ORV fans! Questions about scenarios, constellations, and world building.',
                color: Colors.blue,
                icon: Icons.psychology,
                onTap: () => _navigateToGame(context, Difficulty.normal),
              ),

              const SizedBox(height: 16),

              _buildDifficultyCard(
                context,
                difficulty: Difficulty.difficult,
                title: 'Difficult',
                description:
                    'For ORV experts! Deep lore questions about minor details and theories.',
                color: Colors.red,
                icon: Icons.workspace_premium,
                onTap: () => _navigateToGame(context, Difficulty.difficult),
              ),

              const SizedBox(height: 32),

              // Game Instructions
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.dividerColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'How to Play',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildInstructionPoint(
                      context,
                      '• Read each statement carefully',
                    ),
                    _buildInstructionPoint(
                      context,
                      '• Swipe RIGHT for TRUE, LEFT for FALSE',
                    ),
                    _buildInstructionPoint(
                      context,
                      '• Answer quickly and accurately for more points',
                    ),
                    _buildInstructionPoint(
                      context,
                      '• Complete all questions to see your results',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Daily Limit: 10 rounds per day',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.primaryColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDifficultyCard(
    BuildContext context, {
    required Difficulty difficulty,
    required String title,
    required String description,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);

    return Card(
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(20.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(description, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.star, color: color, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '${SwipeMatchSettings.questionsPerRound[difficulty]} questions',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: color,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Icon(Icons.emoji_events, color: color, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '${SwipeMatchSettings.pointsPerCorrectAnswer[difficulty]} points each',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: color,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, color: theme.dividerColor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInstructionPoint(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
    );
  }

  void _navigateToGame(BuildContext context, Difficulty difficulty) {
    Widget gameScreen;

    // Reset any existing session before starting a new game
    Provider.of<SwipeMatchProvider>(context, listen: false).resetSession();

    switch (difficulty) {
      case Difficulty.easy:
        gameScreen = const EasySwipeMatchScreen();
        break;
      case Difficulty.normal:
        gameScreen = const NormalSwipeMatchScreen();
        break;
      case Difficulty.difficult:
        gameScreen = const DifficultSwipeMatchScreen();
        break;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => gameScreen),
    );
  }
}
