import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/points_provider.dart';
import '../providers/auth_provider.dart';

class LevelDisplayWidget extends StatelessWidget {
  final bool showDetails;
  final bool showProgress;

  const LevelDisplayWidget({
    super.key,
    this.showDetails = false,
    this.showProgress = true,
  });

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final pointsProvider = Provider.of<PointsProvider>(context);
    final theme = Theme.of(context);

    if (authProvider.user == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.primaryColor.withValues(alpha: 0.1),
            theme.primaryColor.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.primaryColor.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Level header
          Row(
            children: [
              // Level badge
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: pointsProvider.isConstellation
                      ? Colors.amber.withValues(alpha: 0.2)
                      : theme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: pointsProvider.isConstellation
                        ? Colors.amber
                        : theme.primaryColor,
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Text(
                    '${pointsProvider.currentLevel}',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: pointsProvider.isConstellation
                          ? Colors.amber
                          : theme.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Level info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pointsProvider.levelTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: pointsProvider.isConstellation
                            ? Colors.amber
                            : theme.textTheme.titleMedium?.color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      pointsProvider.rankName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.textTheme.bodyMedium?.color?.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Constellation star
              if (pointsProvider.isConstellation)
                Icon(Icons.star, color: Colors.amber, size: 32),
            ],
          ),

          if (showDetails) ...[
            const SizedBox(height: 16),
            Text(
              pointsProvider.levelDescription,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.8),
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],

          if (showProgress) ...[
            const SizedBox(height: 16),
            // Progress bar
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Progress to ${pointsProvider.nextLevelTitle ?? 'Max Level'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      pointsProvider.progressText,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color?.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: pointsProvider.progressPercentage,
                  backgroundColor: theme.colorScheme.surface,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    pointsProvider.isConstellation
                        ? Colors.amber
                        : theme.primaryColor,
                  ),
                ),
              ],
            ),
          ],

          // Points info
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Points',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color?.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                    Text(
                      '${pointsProvider.userPoints}',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: pointsProvider.isConstellation
                            ? Colors.amber
                            : theme.primaryColor,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Range',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color?.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                    Text(
                      pointsProvider.pointsRangeText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CompactLevelDisplay extends StatelessWidget {
  const CompactLevelDisplay({super.key});

  @override
  Widget build(BuildContext context) {
    final pointsProvider = Provider.of<PointsProvider>(context);
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: pointsProvider.isConstellation
            ? Colors.amber.withValues(alpha: 0.1)
            : theme.primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: pointsProvider.isConstellation
              ? Colors.amber.withValues(alpha: 0.3)
              : theme.primaryColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: pointsProvider.isConstellation
                  ? Colors.amber.withValues(alpha: 0.2)
                  : theme.primaryColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                '${pointsProvider.currentLevel}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: pointsProvider.isConstellation
                      ? Colors.amber
                      : theme.primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            pointsProvider.levelTitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: pointsProvider.isConstellation
                  ? Colors.amber
                  : theme.textTheme.bodyMedium?.color,
            ),
          ),
          if (pointsProvider.isConstellation) ...[
            const SizedBox(width: 4),
            Icon(Icons.star, color: Colors.amber, size: 16),
          ],
        ],
      ),
    );
  }
}
