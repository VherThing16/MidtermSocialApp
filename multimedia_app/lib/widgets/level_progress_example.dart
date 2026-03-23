import 'package:flutter/material.dart';
import '../models/user_stats_model.dart';
import 'level_details_modal.dart';

/// Example widget showing how to use the floating level progress dialog
class LevelProgressExample extends StatelessWidget {
  const LevelProgressExample({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Level Progress Example')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () {
                // Show level progress dialog without user stats (for moderators)
                LevelDetailsModal.show(context: context, isModerator: false);
              },
              child: const Text('Show Level Progress'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                // Show level progress dialog with mock user stats
                final mockStats = UserStatsModel(
                  totalPoints: 1500,
                  currentLevelPoints: 350,
                  pointsToNextLevel: 150,
                  currentRank: 'Rising Star',
                  rankBadge: 'bronze',
                  incarnationTitle: 'Dormant Incarnation',
                );

                LevelDetailsModal.show(
                  context: context,
                  userStats: mockStats,
                  isModerator: false,
                );
              },
              child: const Text('Show Level Progress with Stats'),
            ),
          ],
        ),
      ),
    );
  }
}
