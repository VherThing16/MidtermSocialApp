import 'package:flutter/material.dart';
import '../core/level_definitions.dart';
import '../models/user_stats_model.dart';

class LevelDetailsModal extends StatelessWidget {
  final UserStatsModel? userStats;
  final bool isModerator;

  const LevelDetailsModal({
    super.key,
    this.userStats,
    this.isModerator = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: MediaQuery.of(context).size.width * 0.9,
      constraints: const BoxConstraints(maxHeight: 600, maxWidth: 400),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: isDarkMode
                  ? const Color(0xFF2A2A2A)
                  : const Color(0xFFF5F5F5),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.amber,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.star, color: Colors.black, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isModerator ? 'Level System' : 'Your Level Progress',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDarkMode ? Colors.white : Colors.black,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Content
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isModerator && userStats != null) ...[
                    // Current Level Status
                    _buildCurrentLevelStatus(context, userStats!),
                    const SizedBox(height: 24),
                  ],

                  // All Levels List
                  _buildLevelsList(context),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentLevelStatus(BuildContext context, UserStatsModel stats) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    // Calculate level based on actual thresholds
    int currentLevel = 1;
    int maxLevel = isModerator
        ? 11
        : 10; // Non-moderators can only reach level 10
    for (int i = maxLevel; i >= 1; i--) {
      int? threshold = LevelDefinitions.levelThresholds[i.toString()];
      if (threshold != null && stats.totalPoints >= threshold) {
        currentLevel = i;
        break;
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey[800] : Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.amber.withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.amber,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Level $currentLevel',
                  style: const TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  stats.currentRank,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            stats.incarnationTitle ?? 'Unknown Title',
            style: TextStyle(
              fontSize: 14,
              color: isDarkMode ? Colors.grey[300] : Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: stats.pointsToNextLevel > 0
                ? (stats.currentLevelPoints /
                      (stats.currentLevelPoints + stats.pointsToNextLevel))
                : 1.0,
            backgroundColor: isDarkMode ? Colors.grey[700] : Colors.grey[300],
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.amber),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${stats.currentLevelPoints} pts',
                style: TextStyle(
                  fontSize: 12,
                  color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
              Text(
                stats.pointsToNextLevel > 0
                    ? '${stats.pointsToNextLevel} pts to next'
                    : 'Max Level',
                style: TextStyle(
                  fontSize: 12,
                  color: isDarkMode ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLevelsList(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    // Calculate level based on actual thresholds
    int currentLevel = 1;
    if (userStats != null) {
      int maxLevel = isModerator
          ? 11
          : 10; // Non-moderators can only reach level 10
      for (int i = maxLevel; i >= 1; i--) {
        int? threshold = LevelDefinitions.levelThresholds[i.toString()];
        if (threshold != null && userStats!.totalPoints >= threshold) {
          currentLevel = i;
          break;
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'All Levels',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDarkMode ? Colors.white : Colors.black,
          ),
        ),
        const SizedBox(height: 16),
        ...LevelDefinitions.levels
            .asMap()
            .entries
            .where((entry) {
              // Hide Level 11 from non-moderators (Easter Egg)
              final levelNumber = entry.key + 1;
              return isModerator || levelNumber != 11;
            })
            .map((entry) {
              final index = entry.key;
              final level = entry.value;
              final levelNumber = index + 1;
              final isCurrentLevel =
                  !isModerator && levelNumber == currentLevel;
              final isCompleted = !isModerator && levelNumber < currentLevel;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isCurrentLevel
                      ? Colors.amber.withValues(alpha: 0.2)
                      : isCompleted
                      ? Colors.green.withValues(alpha: 0.1)
                      : isDarkMode
                      ? Colors.grey[800]
                      : Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isCurrentLevel
                        ? Colors.amber
                        : isCompleted
                        ? Colors.green
                        : Colors.transparent,
                    width: isCurrentLevel || isCompleted ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isCurrentLevel
                            ? Colors.amber
                            : isCompleted
                            ? Colors.green
                            : isDarkMode
                            ? Colors.grey[700]
                            : Colors.grey[300],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            level['title'] as String,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDarkMode ? Colors.white : Colors.black,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            level['description'] as String,
                            style: TextStyle(
                              fontSize: 12,
                              color: isDarkMode
                                  ? Colors.grey[400]
                                  : Colors.grey[600],
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${level['pointsRequired']} points required',
                            style: TextStyle(
                              fontSize: 11,
                              color: isDarkMode
                                  ? Colors.grey[500]
                                  : Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isCurrentLevel)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'CURRENT',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    if (isCompleted)
                      const Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 20,
                      ),
                  ],
                ),
              );
            }),
      ],
    );
  }

  static void show({
    required BuildContext context,
    UserStatsModel? userStats,
    bool isModerator = false,
  }) {
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (context) =>
          LevelDetailsModal(userStats: userStats, isModerator: isModerator),
    );
  }
}
