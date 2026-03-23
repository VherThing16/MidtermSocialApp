import 'package:flutter/material.dart';
import '../models/user_stats_model.dart';
import 'level_details_modal.dart';

class LevelProgressDialog {
  static void show({
    required BuildContext context,
    UserStatsModel? userStats,
    bool isModerator = false,
  }) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: LevelDetailsModal(
          userStats: userStats,
          isModerator: isModerator,
        ),
      ),
    );
  }
}
