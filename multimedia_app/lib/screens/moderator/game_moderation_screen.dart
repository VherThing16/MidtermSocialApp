import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/moderator_provider.dart';
import '../../models/swipe_match_models.dart';
import 'points_management_screen.dart';
import 'question_management_screen.dart';
import 'user_management_screen.dart';

class GameModerationScreen extends StatefulWidget {
  const GameModerationScreen({Key? key}) : super(key: key);

  @override
  State<GameModerationScreen> createState() => _GameModerationScreenState();
}

class _GameModerationScreenState extends State<GameModerationScreen> {
  bool _isCheckingModerator = true;
  bool _isModerator = false;

  @override
  void initState() {
    super.initState();
    _checkModeratorStatus();
  }

  Future<void> _checkModeratorStatus() async {
    try {
      final moderatorProvider = Provider.of<ModeratorProvider>(
        context,
        listen: false,
      );
      final isMod = await moderatorProvider.isModerator();

      if (mounted) {
        setState(() {
          _isCheckingModerator = false;
          _isModerator = isMod;
        });

        if (isMod) {
          moderatorProvider.loadModeratorGameData();
        }
      }
    } catch (e) {
      debugPrint('Error checking moderator status: $e');
      if (mounted) {
        setState(() {
          _isCheckingModerator = false;
          _isModerator = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isCheckingModerator) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!_isModerator) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Access Denied'),
          backgroundColor: Colors.red,
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.block, size: 64, color: Colors.red),
              SizedBox(height: 16),
              Text(
                'Access Denied',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                'You need moderator privileges to access this area.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    return Consumer<ModeratorProvider>(
      builder: (context, moderatorProvider, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Game Moderation'),
            backgroundColor: Colors.deepPurple,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => moderatorProvider.loadModeratorGameData(),
              ),
            ],
          ),
          body: moderatorProvider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Points Settings Card
                      Card(
                        elevation: 4,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.star, color: Colors.amber),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Points Settings',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ...Difficulty.values.map((difficulty) {
                                final points =
                                    moderatorProvider
                                        .pointsSettings[difficulty] ??
                                    0;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${difficulty.name[0].toUpperCase()}${difficulty.name.substring(1).toLowerCase()}:',
                                        style: const TextStyle(fontSize: 16),
                                      ),
                                      Chip(
                                        label: Text(
                                          '$points points',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        backgroundColor: _getDifficultyColor(
                                          difficulty,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const PointsManagementScreen(),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.edit),
                                  label: const Text('Edit Points'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.amber,
                                    foregroundColor: Colors.black,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Questions Management Card
                      Card(
                        elevation: 4,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.quiz, color: Colors.blue),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Questions Management',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const Spacer(),
                                  Chip(
                                    label: Text(
                                      '${moderatorProvider.customQuestions.length}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    backgroundColor: Colors.blue.shade100,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Manage custom trivia questions for the Swipe Match game.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                const QuestionManagementScreen(),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.manage_search),
                                      label: const Text('Manage Questions'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.blue,
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                const QuestionManagementScreen(
                                                  initialTab: 1,
                                                ),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.add),
                                      label: const Text('Add Question'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // User Management Card
                      Card(
                        elevation: 4,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.people, color: Colors.green),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'User Management',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Manage user accounts and points.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            const UserManagementScreen(),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.manage_accounts),
                                  label: const Text('Manage Users'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Recent Custom Questions Preview
                      if (moderatorProvider.customQuestions.isNotEmpty)
                        Card(
                          elevation: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.history,
                                      color: Colors.orange,
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'Recent Custom Questions',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                ...moderatorProvider.customQuestions
                                    .take(3)
                                    .map(
                                      (question) => Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 4,
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              question.isActive
                                                  ? Icons.check_circle
                                                  : Icons.cancel,
                                              color: question.isActive
                                                  ? Colors.green
                                                  : Colors.red,
                                              size: 20,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                question.statement.substring(
                                                      0,
                                                      question
                                                                  .statement
                                                                  .length >
                                                              50
                                                          ? 50
                                                          : question
                                                                .statement
                                                                .length,
                                                    ) +
                                                    (question.statement.length >
                                                            50
                                                        ? '...'
                                                        : ''),
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                            Chip(
                                              label: Text(
                                                question.difficulty.name,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                ),
                                              ),
                                              backgroundColor:
                                                  _getDifficultyColor(
                                                    question.difficulty,
                                                  ),
                                              materialTapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                    .toList(),
                                if (moderatorProvider.customQuestions.length >
                                    3)
                                  TextButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const QuestionManagementScreen(),
                                        ),
                                      );
                                    },
                                    child: const Text('View all questions'),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Color _getDifficultyColor(Difficulty difficulty) {
    switch (difficulty) {
      case Difficulty.easy:
        return Colors.green.shade100;
      case Difficulty.normal:
        return Colors.orange.shade100;
      case Difficulty.difficult:
        return Colors.red.shade100;
    }
  }
}
