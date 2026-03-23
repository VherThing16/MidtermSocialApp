import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/moderator_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/post_action_model.dart';
import '../../core/theme.dart';

class PetitionScreen extends StatefulWidget {
  const PetitionScreen({super.key});

  @override
  State<PetitionScreen> createState() => _PetitionScreenState();
}

class _PetitionScreenState extends State<PetitionScreen> {
  final TextEditingController _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _showPetitionDialog(PostActionModel action) {
    _reasonController.clear();
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Petition ${action.actionType.name} Action'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Action: ${action.actionType.name.toUpperCase()}'),
              Text('Reason: ${action.reason}'),
              Text('Date: ${action.createdAt.toDate().toString().substring(0, 16)}'),
              const SizedBox(height: 16),
              const Text('Why should this action be reviewed?'),
              const SizedBox(height: 8),
              TextField(
                controller: _reasonController,
                maxLines: 4,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Explain why this action should be reconsidered...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                if (_reasonController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please provide a reason')),
                  );
                  return;
                }

                Navigator.pop(context);

                final moderatorProvider = Provider.of<ModeratorProvider>(
                  context,
                  listen: false,
                );

                await moderatorProvider.submitPetition(
                  action.id,
                  _reasonController.text.trim(),
                );

                if (moderatorProvider.errorMessage != null) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(moderatorProvider.errorMessage!),
                        backgroundColor: AppTheme.errorColor,
                      ),
                    );
                  }
                } else {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Petition submitted successfully'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                }
              },
              child: const Text('Submit Petition'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildActionCard(PostActionModel action) {
    bool hasPetition = action.petitionId != null;
    
    return Card(
      margin: const EdgeInsets.all(8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  action.actionType == PostActionType.suspend
                      ? Icons.pause_circle
                      : Icons.delete_forever,
                  color: action.actionType == PostActionType.suspend
                      ? Colors.orange
                      : Colors.red,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${action.actionType.name.toUpperCase()} ACTION',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                if (hasPetition)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'PETITIONED',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Reason: ${action.reason}'),
            const SizedBox(height: 4),
            Text('Date: ${action.createdAt.toDate().toString().substring(0, 16)}'),
            const SizedBox(height: 4),
            Text('Moderator: ${action.moderatorId}'),
            const SizedBox(height: 12),
            if (!hasPetition)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _showPetitionDialog(action),
                  icon: const Icon(Icons.gavel),
                  label: const Text('Petition This Action'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Petition already submitted',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Petitions'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: authProvider.user == null
          ? const Center(child: Text('Please sign in to view petitions'))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('postActions')
                  .where('userId', isEqualTo: authProvider.user!.uid)
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.gavel,
                          size: 64,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'No actions found',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'You haven\'t had any posts moderated',
                          style: TextStyle(
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                List<PostActionModel> actions = snapshot.data!.docs
                    .map((doc) => PostActionModel.fromFirestore(doc))
                    .where((action) => 
                        action.status == PostActionStatus.approved &&
                        (action.actionType == PostActionType.suspend ||
                         action.actionType == PostActionType.delete))
                    .toList();

                if (actions.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle,
                          size: 64,
                          color: Colors.green,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'All clear!',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.green,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'You have no moderated posts to petition',
                          style: TextStyle(
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: actions.length,
                  itemBuilder: (context, index) {
                    return _buildActionCard(actions[index]);
                  },
                );
              },
            ),
    );
  }
}
