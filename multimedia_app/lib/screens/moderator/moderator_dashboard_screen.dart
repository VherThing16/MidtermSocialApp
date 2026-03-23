import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/moderator_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/post_provider.dart';
import '../../models/post_model.dart';
import '../../models/post_action_model.dart';
import '../../core/theme.dart';

class ModeratorDashboardScreen extends StatefulWidget {
  const ModeratorDashboardScreen({super.key});

  @override
  State<ModeratorDashboardScreen> createState() =>
      _ModeratorDashboardScreenState();
}

class _ModeratorDashboardScreenState extends State<ModeratorDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _reasonController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final moderatorProvider = Provider.of<ModeratorProvider>(
      context,
      listen: false,
    );
    await moderatorProvider.fetchPostActions();
    await moderatorProvider.fetchPetitions();
  }

  void _showPostActionDialog(PostModel post, String actionType) {
    String title = actionType == 'suspend' ? 'Suspend Post' : 'Delete Post';
    String actionText = actionType == 'suspend' ? 'Suspend' : 'Delete';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Please provide a reason for this action:'),
              const SizedBox(height: 16),
              TextField(
                controller: _reasonController,
                maxLines: 3,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Enter reason...',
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
                _reasonController.clear();

                final moderatorProvider = Provider.of<ModeratorProvider>(
                  context,
                  listen: false,
                );

                if (actionType == 'suspend') {
                  await moderatorProvider.suspendPost(
                    post.id,
                    post.userId,
                    _reasonController.text.trim(),
                  );
                } else {
                  await moderatorProvider.deletePost(
                    post.id,
                    post.userId,
                    _reasonController.text.trim(),
                  );
                }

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
                      SnackBar(
                        content: Text('Post $actionText successfully'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                }
              },
              child: Text(
                actionText,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showPetitionDialog(PostPetitionModel petition) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        bool approved = false;
        String reviewNote = '';

        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Review Petition'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Petition Reason: ${petition.reason}'),
                  const SizedBox(height: 16),
                  const Text('Decision:'),
                  Row(
                    children: [
                      Radio<bool>(
                        value: true,
                        groupValue: approved,
                        onChanged: (value) => setState(() => approved = value!),
                      ),
                      const Text('Approve'),
                      const SizedBox(width: 20),
                      Radio<bool>(
                        value: false,
                        groupValue: approved,
                        onChanged: (value) => setState(() => approved = value!),
                      ),
                      const Text('Reject'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    onChanged: (value) => reviewNote = value,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'Review note (optional)',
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
                    Navigator.pop(context);

                    final moderatorProvider = Provider.of<ModeratorProvider>(
                      context,
                      listen: false,
                    );

                    await moderatorProvider.reviewPetition(
                      petition.id,
                      approved,
                      reviewNote.isNotEmpty ? reviewNote : null,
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
                          SnackBar(
                            content: Text(
                              'Petition ${approved ? "approved" : "rejected"}',
                            ),
                            backgroundColor: approved
                                ? Colors.green
                                : Colors.orange,
                          ),
                        );
                      }
                    }
                  },
                  child: Text(
                    'Submit Decision',
                    style: TextStyle(
                      color: approved ? Colors.green : Colors.orange,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildPostsTab() {
    return Consumer<PostProvider>(
      builder: (context, postProvider, child) {
        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('posts')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Center(child: Text('No posts found'));
            }

            return ListView.builder(
              itemCount: snapshot.data!.docs.length,
              itemBuilder: (context, index) {
                DocumentSnapshot doc = snapshot.data!.docs[index];
                PostModel post = PostModel.fromFirestore(doc);

                if (post.isDeleted) return const SizedBox.shrink();

                return Card(
                  margin: const EdgeInsets.all(8),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundImage: NetworkImage(
                                'https://api.dicebear.com/7.x/avataaars/svg?seed=${post.userId}',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'User: ${post.userId}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '${post.createdAt.toDate().toString().substring(0, 16)}',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (post.isSuspended)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'SUSPENDED',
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
                        Text(post.caption),
                        if (post.mediaUrl.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              post.mediaUrl,
                              height: 200,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  height: 200,
                                  color: Colors.grey[300],
                                  child: const Icon(Icons.error),
                                );
                              },
                            ),
                          ),
                        ],
                        if (post.suspensionReason != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.orange.withValues(alpha: 0.1),
                              border: Border.all(color: Colors.orange),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Suspension Reason: ${post.suspensionReason}',
                              style: const TextStyle(color: Colors.orange),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (post.isSuspended)
                              TextButton.icon(
                                onPressed: () async {
                                  final moderatorProvider =
                                      Provider.of<ModeratorProvider>(
                                        context,
                                        listen: false,
                                      );
                                  await moderatorProvider.restorePost(
                                    post.id,
                                    post.userId,
                                  );

                                  if (moderatorProvider.errorMessage != null) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            moderatorProvider.errorMessage!,
                                          ),
                                          backgroundColor: AppTheme.errorColor,
                                        ),
                                      );
                                    }
                                  } else {
                                    if (mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Post restored successfully',
                                          ),
                                          backgroundColor: Colors.green,
                                        ),
                                      );
                                    }
                                  }
                                },
                                icon: const Icon(
                                  Icons.restore,
                                  color: Colors.green,
                                ),
                                label: const Text(
                                  'Restore',
                                  style: TextStyle(color: Colors.green),
                                ),
                              )
                            else ...[
                              TextButton.icon(
                                onPressed: () =>
                                    _showPostActionDialog(post, 'suspend'),
                                icon: const Icon(
                                  Icons.pause,
                                  color: Colors.orange,
                                ),
                                label: const Text(
                                  'Suspend',
                                  style: TextStyle(color: Colors.orange),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () =>
                                    _showPostActionDialog(post, 'delete'),
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                label: const Text(
                                  'Delete',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildActionsTab() {
    return Consumer<ModeratorProvider>(
      builder: (context, moderatorProvider, child) {
        if (moderatorProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (moderatorProvider.postActions.isEmpty) {
          return const Center(child: Text('No post actions found'));
        }

        return ListView.builder(
          itemCount: moderatorProvider.postActions.length,
          itemBuilder: (context, index) {
            PostActionModel action = moderatorProvider.postActions[index];

            return Card(
              margin: const EdgeInsets.all(8),
              child: ListTile(
                title: Text(
                  '${action.actionType.name.toUpperCase()} - Post ${action.postId}',
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Reason: ${action.reason}'),
                    Text(
                      'Date: ${action.createdAt.toDate().toString().substring(0, 16)}',
                    ),
                    Text('Moderator: ${action.moderatorId}'),
                  ],
                ),
                trailing: Icon(
                  action.status == PostActionStatus.approved
                      ? Icons.check_circle
                      : Icons.pending,
                  color: action.status == PostActionStatus.approved
                      ? Colors.green
                      : Colors.orange,
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPetitionsTab() {
    return Consumer<ModeratorProvider>(
      builder: (context, moderatorProvider, child) {
        if (moderatorProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (moderatorProvider.petitions.isEmpty) {
          return const Center(child: Text('No petitions found'));
        }

        return ListView.builder(
          itemCount: moderatorProvider.petitions.length,
          itemBuilder: (context, index) {
            PostPetitionModel petition = moderatorProvider.petitions[index];

            return Card(
              margin: const EdgeInsets.all(8),
              child: ListTile(
                title: Text(
                  'Petition for Post Action ${petition.postActionId}',
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Reason: ${petition.reason}'),
                    Text(
                      'Date: ${petition.createdAt.toDate().toString().substring(0, 16)}',
                    ),
                    Text('User: ${petition.userId}'),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      petition.status == PostActionStatus.pending
                          ? Icons.pending
                          : petition.status == PostActionStatus.approved
                          ? Icons.check_circle
                          : Icons.cancel,
                      color: petition.status == PostActionStatus.pending
                          ? Colors.orange
                          : petition.status == PostActionStatus.approved
                          ? Colors.green
                          : Colors.red,
                    ),
                    if (petition.status == PostActionStatus.pending)
                      IconButton(
                        icon: Icon(Icons.rate_review),
                        onPressed: () => _showPetitionDialog(petition),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    if (authProvider.userModel?.isModerator != true) {
      return Scaffold(
        appBar: AppBar(title: const Text('Access Denied')),
        body: const Center(
          child: Text('You do not have permission to access this page.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Moderator Dashboard'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Posts', icon: Icon(Icons.post_add)),
            Tab(text: 'Actions', icon: Icon(Icons.history)),
            Tab(text: 'Petitions', icon: Icon(Icons.gavel)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildPostsTab(), _buildActionsTab(), _buildPetitionsTab()],
      ),
    );
  }
}
