import 'package:flutter/material.dart';
import '../models/user_stats_model.dart';
import 'points_details_modal.dart';

class PointsProgressDialog {
  static void show({
    required BuildContext context,
    UserStatsModel? userStats,
    bool isModerator = false,
  }) {
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (context) => PointsDetailsModal(
        userStats: userStats,
        isModerator: isModerator,
      ),
    );
  }
}
