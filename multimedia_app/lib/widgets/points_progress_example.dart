import 'package:flutter/material.dart';
import '../models/user_stats_model.dart';
import 'points_details_modal.dart';

/// Example widget showing how to use the floating points progress dialog
class PointsProgressExample extends StatelessWidget {
  const PointsProgressExample({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Points Progress Example'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () {
                // Show points dialog without user stats (for moderators)
                PointsDetailsModal.show(
                  context: context,
                  isModerator: false,
                );
              },
              child: const Text('Show Points Details'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                // Show points dialog with mock user stats
                final mockStats = UserStatsModel(
                  totalPoints: 1500,
                  currentLevelPoints: 350,
                  pointsToNextLevel: 150,
                  currentRank: 'Rising Star',
                  rankBadge: 'bronze',
                  incarnationTitle: 'Dormant Incarnation',
                );
                
                PointsDetailsModal.show(
                  context: context,
                  userStats: mockStats,
                  isModerator: false,
                );
              },
              child: const Text('Show Points Details with Stats'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                // Show points dialog for moderator
                PointsDetailsModal.show(
                  context: context,
                  isModerator: true,
                );
              },
              child: const Text('Show Points Details (Moderator)'),
            ),
          ],
        ),
      ),
    );
  }
}
