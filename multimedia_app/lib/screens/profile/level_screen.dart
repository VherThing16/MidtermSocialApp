import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/points_provider.dart';
import '../../widgets/level_details_modal.dart';
import '../../models/user_stats_model.dart';
import '../../core/level_definitions.dart';

class LevelScreen extends StatefulWidget {
  const LevelScreen({super.key});

  @override
  State<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends State<LevelScreen> {
  @override
  void initState() {
    super.initState();
    // Initialize points data when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final pointsProvider = Provider.of<PointsProvider>(
        context,
        listen: false,
      );

      if (authProvider.user != null) {
        pointsProvider.initializePointsData(authProvider.user!.uid);
      }
    });
  }

  UserStatsModel? _createUserStatsModel(PointsProvider pointsProvider) {
    if (pointsProvider.userLevelInfo == null) return null;

    final currentLevelThreshold = LevelDefinitions.getLevelThreshold(
      pointsProvider.currentLevel,
    );
    final nextLevelThreshold = pointsProvider.nextLevelPointsRequired;

    return UserStatsModel(
      totalPoints: pointsProvider.userPoints,
      currentLevelPoints: pointsProvider.userPoints - currentLevelThreshold,
      pointsToNextLevel: nextLevelThreshold != null
          ? nextLevelThreshold - pointsProvider.userPoints
          : 0,
      currentRank: pointsProvider.rankName,
      rankBadge: pointsProvider.badge,
      isConstellation: pointsProvider.isConstellation,
      isFallenConstellation: pointsProvider.isFallenConstellation,
      incarnationTitle: pointsProvider.levelTitle,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final pointsProvider = Provider.of<PointsProvider>(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        title: Text(
          'Level Progress',
          style: TextStyle(
            color: theme.brightness == Brightness.dark
                ? Colors.white
                : Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: theme.brightness == Brightness.dark
                ? Colors.white
                : Colors.black,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: authProvider.userModel == null
          ? Center(
              child: Text(
                'Please sign in to view your level progress',
                style:
                    theme.textTheme.bodyMedium?.copyWith(
                      color: theme.textTheme.bodyMedium?.color?.withValues(
                        alpha: 0.7,
                      ),
                    ) ??
                    TextStyle(color: Colors.grey),
              ),
            )
          : pointsProvider.isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: theme.colorScheme.secondary,
              ),
            )
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: LevelDetailsModal(
                  userStats: _createUserStatsModel(pointsProvider),
                  isModerator: authProvider.userModel?.isModerator ?? false,
                ),
              ),
            ),
    );
  }
}
