import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/moderator_provider.dart';
import '../../models/swipe_match_models.dart';

class QuestionManagementScreen extends StatefulWidget {
  final int initialTab;
  
  const QuestionManagementScreen({Key? key, this.initialTab = 0}) : super(key: key);

  @override
  State<QuestionManagementScreen> createState() => _QuestionManagementScreenState();
}

class _QuestionManagementScreenState extends State<QuestionManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  final _statementController = TextEditingController();
  final _explanationController = TextEditingController();
  Difficulty _selectedDifficulty = Difficulty.easy;
  bool _isCorrect = true;
  final _categoryController = TextEditingController(text: 'General');

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.index = widget.initialTab;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _statementController.dispose();
    _explanationController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _addQuestion() async {
    if (_statementController.text.trim().isEmpty ||
        _explanationController.text.trim().isEmpty ||
        _categoryController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all fields'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final moderatorProvider = Provider.of<ModeratorProvider>(context, listen: false);
    
    try {
      await moderatorProvider.addCustomQuestion(
        statement: _statementController.text.trim(),
        isCorrect: _isCorrect,
        explanation: _explanationController.text.trim(),
        difficulty: _selectedDifficulty,
        category: _categoryController.text.trim(),
      );
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Question added successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        _clearForm();
        _tabController.animateTo(0); // Switch to list view
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error adding question: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _clearForm() {
    _statementController.clear();
    _explanationController.clear();
    _categoryController.text = 'General';
    _selectedDifficulty = Difficulty.easy;
    _isCorrect = true;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ModeratorProvider>(
      builder: (context, moderatorProvider, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Question Management'),
            backgroundColor: Colors.deepPurple,
            foregroundColor: Colors.white,
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              labelColor: Colors.white,
              tabs: const [
                Tab(text: 'Questions', icon: Icon(Icons.list)),
                Tab(text: 'Add New', icon: Icon(Icons.add)),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildQuestionsList(moderatorProvider),
              _buildAddQuestionForm(moderatorProvider),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuestionsList(ModeratorProvider moderatorProvider) {
    if (moderatorProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (moderatorProvider.customQuestions.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.quiz_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No custom questions yet',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Add your first custom question to get started',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: moderatorProvider.customQuestions.length,
      itemBuilder: (context, index) {
        final question = moderatorProvider.customQuestions[index];
        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      question.isActive ? Icons.check_circle : Icons.cancel,
                      color: question.isActive ? Colors.green : Colors.red,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        question.statement,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (value) async {
                        switch (value) {
                          case 'toggle':
                            await moderatorProvider.toggleQuestionActive(question.id);
                            break;
                          case 'delete':
                            _showDeleteConfirmation(question);
                            break;
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'toggle',
                          child: Row(
                            children: [
                              Icon(
                                question.isActive ? Icons.toggle_off : Icons.toggle_on,
                              ),
                              const SizedBox(width: 8),
                              Text(question.isActive ? 'Deactivate' : 'Activate'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: const [
                              Icon(Icons.delete, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Delete', style: TextStyle(color: Colors.red)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Answer: ${question.isCorrect ? 'True' : 'False'}',
                  style: TextStyle(
                    color: question.isCorrect ? Colors.green : Colors.red,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Explanation: ${question.explanation}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Chip(
                      label: Text(
                        question.difficulty.name.capitalize(),
                        style: const TextStyle(fontSize: 12),
                      ),
                      backgroundColor: _getDifficultyColor(question.difficulty),
                    ),
                    const SizedBox(width: 8),
                    Chip(
                      label: Text(
                        question.category,
                        style: const TextStyle(fontSize: 12),
                      ),
                      backgroundColor: Colors.grey[200],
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

  Widget _buildAddQuestionForm(ModeratorProvider moderatorProvider) {
    return SingleChildScrollView(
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
                  const Text(
                    'Add New Question',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  TextField(
                    controller: _statementController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Question Statement',
                      border: OutlineInputBorder(),
                      hintText: 'Enter the trivia question statement...',
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  DropdownButtonFormField<Difficulty>(
                    value: _selectedDifficulty,
                    decoration: const InputDecoration(
                      labelText: 'Difficulty',
                      border: OutlineInputBorder(),
                    ),
                    items: Difficulty.values.map((difficulty) {
                      return DropdownMenuItem(
                        value: difficulty,
                        child: Row(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: _getDifficultyColor(difficulty),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(difficulty.name.capitalize()),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedDifficulty = value;
                        });
                      }
                    },
                  ),
                  
                  const SizedBox(height: 16),
                  
                  TextField(
                    controller: _categoryController,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(),
                      hintText: 'e.g., Characters, Plot, World Building',
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  const Text(
                    'Correct Answer:',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile<bool>(
                          title: const Text('True'),
                          value: true,
                          groupValue: _isCorrect,
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _isCorrect = value;
                              });
                            }
                          },
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<bool>(
                          title: const Text('False'),
                          value: false,
                          groupValue: _isCorrect,
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _isCorrect = value;
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  
                  TextField(
                    controller: _explanationController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Explanation',
                      border: OutlineInputBorder(),
                      hintText: 'Explain why this answer is correct...',
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _clearForm,
                          icon: const Icon(Icons.clear),
                          label: const Text('Clear'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: moderatorProvider.isLoading ? null : _addQuestion,
                          icon: moderatorProvider.isLoading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.add),
                          label: Text(moderatorProvider.isLoading ? 'Adding...' : 'Add Question'),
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
        ],
      ),
    );
  }

  void _showDeleteConfirmation(TriviaQuestion question) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Question'),
        content: Text('Are you sure you want to delete this question?\n\n"${question.statement}"'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final moderatorProvider = Provider.of<ModeratorProvider>(context, listen: false);
              await moderatorProvider.deleteCustomQuestion(question.id);
              
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Question deleted successfully!'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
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

extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1).toLowerCase()}";
  }
}
