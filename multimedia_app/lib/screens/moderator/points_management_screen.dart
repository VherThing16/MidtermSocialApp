import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/moderator_provider.dart';
import '../../models/swipe_match_models.dart';

class PointsManagementScreen extends StatefulWidget {
  const PointsManagementScreen({Key? key}) : super(key: key);

  @override
  State<PointsManagementScreen> createState() => _PointsManagementScreenState();
}

class _PointsManagementScreenState extends State<PointsManagementScreen> {
  final Map<Difficulty, TextEditingController> _controllers = {};
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    final moderatorProvider = Provider.of<ModeratorProvider>(
      context,
      listen: false,
    );

    for (Difficulty difficulty in Difficulty.values) {
      final points = moderatorProvider.pointsSettings[difficulty] ?? 0;
      _controllers[difficulty] = TextEditingController(text: points.toString());
    }

    for (var controller in _controllers.values) {
      controller.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _onTextChanged() {
    final moderatorProvider = Provider.of<ModeratorProvider>(
      context,
      listen: false,
    );
    bool changes = false;

    for (Difficulty difficulty in Difficulty.values) {
      final currentValue = int.tryParse(_controllers[difficulty]!.text) ?? 0;
      final originalValue = moderatorProvider.pointsSettings[difficulty] ?? 0;
      if (currentValue != originalValue) {
        changes = true;
        break;
      }
    }

    if (_hasChanges != changes) {
      setState(() {
        _hasChanges = changes;
      });
    }
  }

  Future<void> _savePoints() async {
    final moderatorProvider = Provider.of<ModeratorProvider>(
      context,
      listen: false,
    );
    try {
      for (Difficulty difficulty in Difficulty.values) {
        final points = int.tryParse(_controllers[difficulty]!.text) ?? 0;
        if (points > 0) {
          await moderatorProvider.updatePoints(difficulty, points);
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Points settings updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating points: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _resetToDefaults() {
    for (Difficulty difficulty in Difficulty.values) {
      final defaultValue =
          SwipeMatchSettings.pointsPerCorrectAnswer[difficulty] ?? 0;
      _controllers[difficulty]!.text = defaultValue.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ModeratorProvider>(
      builder: (context, moderatorProvider, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Points Management'),
            backgroundColor: Colors.deepPurple,
            foregroundColor: Colors.white,
            actions: [
              if (_hasChanges)
                TextButton(
                  onPressed: _savePoints,
                  child: const Text(
                    'Save',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          body: moderatorProvider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Card(
                        elevation: 4,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.info, color: Colors.blue),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Configure the points awarded for correct answers in each difficulty level.',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[700],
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

                      Expanded(
                        child: Card(
                          elevation: 4,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                const Text(
                                  'Points per Correct Answer',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 16),

                                ...Difficulty.values.map((difficulty) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 12,
                                          height: 12,
                                          decoration: BoxDecoration(
                                            color: _getDifficultyColor(
                                              difficulty,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        SizedBox(
                                          width: 100,
                                          child: Text(
                                            difficulty.name.capitalize(),
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: TextField(
                                            controller:
                                                _controllers[difficulty],
                                            keyboardType: TextInputType.number,
                                            decoration: InputDecoration(
                                              labelText: 'Points',
                                              border:
                                                  const OutlineInputBorder(),
                                              suffixText: 'points',
                                              errorText: _getValidationError(
                                                _controllers[difficulty]!.text,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Text(
                                          'Max: ${SwipeMatchSettings.maxPointsPerRound[difficulty]}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _resetToDefaults,
                              icon: const Icon(Icons.restore),
                              label: const Text('Reset to Defaults'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.orange,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _hasChanges ? _savePoints : null,
                              icon: const Icon(Icons.save),
                              label: const Text('Save Changes'),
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
        );
      },
    );
  }

  String? _getValidationError(String value) {
    final points = int.tryParse(value);
    if (points == null) {
      return 'Must be a number';
    }
    if (points < 0) {
      return 'Must be positive';
    }
    if (points > 100) {
      return 'Maximum 100 points';
    }
    return null;
  }

  Color _getDifficultyColor(Difficulty difficulty) {
    switch (difficulty) {
      case Difficulty.easy:
        return Colors.green;
      case Difficulty.normal:
        return Colors.orange;
      case Difficulty.difficult:
        return Colors.red;
    }
  }
}

extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1).toLowerCase()}";
  }
}
