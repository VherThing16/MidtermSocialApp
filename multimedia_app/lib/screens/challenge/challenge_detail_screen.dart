import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'dart:typed_data';
import '../../providers/challenge_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/challenge_model.dart';
import '../../models/challenge_submission_model.dart';
import '../../models/post_model.dart';
import '../../core/theme.dart';
import '../../widgets/adaptive_image_widget.dart';
import '../../widgets/post_card.dart';
import '../create/create_post_screen.dart';
import '../home/post_detail_screen.dart';
import 'create_challenge_screen.dart';
import '../../services/firestore_service.dart';

class ChallengeDetailScreen extends StatefulWidget {
  final ChallengeModel challenge;

  const ChallengeDetailScreen({super.key, required this.challenge});

  @override
  State<ChallengeDetailScreen> createState() => _ChallengeDetailScreenState();
}

class _ChallengeDetailScreenState extends State<ChallengeDetailScreen> {
  bool _hasJoined = false;
  final ImagePicker _imagePicker = ImagePicker();
  final FirestoreService _firestoreService = FirestoreService();

  @override
  void initState() {
    super.initState();
    _checkIfJoined();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh challenge data when screen becomes active again
    _refreshChallengeData();
  }

  Future<void> _refreshChallengeData() async {
    final challengeProvider = Provider.of<ChallengeProvider>(
      context,
      listen: false,
    );

    // Refresh challenges to get updated participant count
    await challengeProvider.fetchChallenges();

    // Update local challenge if it exists in the provider
    ChallengeModel? updatedChallenge = challengeProvider.getChallengeById(
      widget.challenge.id,
    );
    if (updatedChallenge != null) {
      setState(() {
        // The widget will automatically use the updated participant count
      });
    }
  }

  Future<void> _checkIfJoined() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final challengeProvider = Provider.of<ChallengeProvider>(
      context,
      listen: false,
    );

    if (authProvider.user == null) return;

    await challengeProvider.fetchUserSubmissions();

    bool hasJoined = challengeProvider.submissions.any(
      (submission) => submission.challengeId == widget.challenge.id,
    );

    setState(() {
      _hasJoined = hasJoined;
    });
  }

  Future<List<PostModel>> _fetchSubmissionPosts(
    List<ChallengeSubmissionModel> submissions,
  ) async {
    List<PostModel> posts = [];

    for (final submission in submissions) {
      try {
        DocumentSnapshot postDoc = await FirebaseFirestore.instance
            .collection('posts')
            .doc(submission.postId)
            .get();

        if (postDoc.exists) {
          posts.add(PostModel.fromFirestore(postDoc));
        }
      } catch (e) {
        debugPrint('Error fetching post ${submission.postId}: $e');
      }
    }

    return posts;
  }

  Future<void> _pickImageAndNavigate() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );

      if (image != null && mounted) {
        if (kIsWeb) {
          // Handle web file picking
          Uint8List bytes = await image.readAsBytes();
          if (mounted) {
            // Get auth provider to check moderator status
            final authProvider = Provider.of<AuthProvider>(
              context,
              listen: false,
            );
            final isModerator = authProvider.userModel?.isModerator ?? false;

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CreatePostScreen(
                  initialMediaFile: null,
                  initialMediaType: 'image',
                  webFileBytes: bytes,
                  webFileName: image.name,
                  isOfficialModPost: isModerator,
                  challenge: widget.challenge,
                ),
              ),
            );
          }
        } else {
          // Handle mobile file picking
          File file = File(image.path);
          if (mounted) {
            // Get auth provider to check moderator status
            final authProvider = Provider.of<AuthProvider>(
              context,
              listen: false,
            );
            final isModerator = authProvider.userModel?.isModerator ?? false;

            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CreatePostScreen(
                  initialMediaFile: file,
                  initialMediaType: 'image',
                  webFileBytes: null,
                  webFileName: null,
                  challengeId: widget.challenge.id,
                  isOfficialModPost: isModerator,
                  challenge: widget.challenge,
                ),
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking image: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: Text('Challenge', style: theme.appBarTheme.titleTextStyle),
        actions: [
          if (widget.challenge.creatorId ==
                  firebase_auth.FirebaseAuth.instance.currentUser?.uid ||
              authProvider.userModel?.isModerator == true)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.redAccent),
              onPressed: () => _confirmDeleteChallenge(context),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 200,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
              ),
              child: widget.challenge.imageUrl.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: AdaptiveImageWidget(
                        imageUrl: widget.challenge.imageUrl,
                        fit: BoxFit.cover,
                        errorWidget: const SizedBox(
                          height: 200,
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.image_not_supported, size: 48),
                                SizedBox(height: 8),
                                Text('Image not available'),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  : Center(
                      child: Icon(
                        Icons.emoji_events,
                        size: 64,
                        color: AppTheme.primaryColor,
                      ),
                    ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.challenge.title,
                    style: AppTheme.headingStyle,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '+${widget.challenge.rewardPoints} pts',
                    style: AppTheme.captionStyle.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(widget.challenge.description, style: AppTheme.bodyStyle),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.schedule, color: AppTheme.primaryColor),
                      const SizedBox(width: 8),
                      Text('Ends:', style: AppTheme.subheadingStyle),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _formatFullDate(widget.challenge.deadline.toDate()),
                    style: AppTheme.bodyStyle,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Icon(Icons.people, color: AppTheme.primaryColor),
                      const SizedBox(width: 8),
                      Text('Participants', style: AppTheme.subheadingStyle),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${widget.challenge.participantCount} people joined',
                    style: AppTheme.bodyStyle,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (authProvider.user != null) ...[
              if (_hasJoined)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    border: Border.all(color: AppTheme.successColor),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, color: AppTheme.successColor),
                      const SizedBox(width: 8),
                      Text(
                        authProvider.userModel?.isModerator == true
                            ? 'You are managing this challenge'
                            : 'You have joined this challenge',
                        style: AppTheme.bodyStyle.copyWith(
                          color: AppTheme.successColor,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ElevatedButton.icon(
                  onPressed: () {
                    // Check if current user is moderator
                    if (authProvider.userModel?.isModerator == true) {
                      // Moderator: Edit challenge
                      _editChallenge();
                    } else {
                      // Regular user: Check if challenge has started
                      DateTime now = DateTime.now();
                      DateTime? startTime = widget.challenge.startDate
                          ?.toDate();

                      if (startTime != null && now.isBefore(startTime)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Challenge has not started yet. You can join when it begins.',
                            ),
                            backgroundColor: Colors.orange,
                          ),
                        );
                        return;
                      }

                      // Regular user: Pick image first, then navigate to create post
                      _pickImageAndNavigate();
                    }
                  },
                  icon: Icon(
                    authProvider.userModel?.isModerator == true
                        ? Icons.edit
                        : Icons.add_photo_alternate,
                  ),
                  label: Text(
                    authProvider.userModel?.isModerator == true
                        ? 'Edit Challenge'
                        : 'Join Challenge',
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 48),
                    backgroundColor: authProvider.userModel?.isModerator == true
                        ? Colors.orange
                        : null,
                  ),
                ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey),
                ),
                child: Column(
                  children: [
                    Icon(Icons.login, size: 48, color: Colors.grey[600]),
                    const SizedBox(height: 8),
                    Text(
                      'Sign in to join this challenge',
                      style: AppTheme.bodyStyle.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (_hasJoined)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Challenge Submissions',
                      style: AppTheme.headingStyle.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Consumer<ChallengeProvider>(
                      builder: (context, challengeProvider, child) {
                        if (challengeProvider.isLoading) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final userSubmissions = challengeProvider.submissions
                            .where(
                              (submission) =>
                                  submission.challengeId == widget.challenge.id,
                            )
                            .toList();

                        if (userSubmissions.isEmpty) {
                          return Container(
                            padding: const EdgeInsets.all(32),
                            child: Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.inbox_outlined,
                                    size: 48,
                                    color: AppTheme.primaryColor.withValues(
                                      alpha: 0.6,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No submissions yet',
                                    style: AppTheme.bodyStyle,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        return FutureBuilder<List<PostModel>>(
                          future: _fetchSubmissionPosts(userSubmissions),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }

                            if (!snapshot.hasData || snapshot.data!.isEmpty) {
                              return Container(
                                padding: const EdgeInsets.all(32),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.inbox_outlined,
                                        size: 48,
                                        color: AppTheme.primaryColor.withValues(
                                          alpha: 0.6,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'No valid submissions found',
                                        style: AppTheme.bodyStyle,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }

                            final posts = snapshot.data!;

                            return ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: posts.length,
                              itemBuilder: (context, index) {
                                final post = posts[index];

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 16.0),
                                  child: PostCard(
                                    post: post,
                                    onTap: () {
                                      // Navigate to post detail screen
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              PostDetailScreen(post: post),
                                        ),
                                      );
                                    },
                                    onSave: () {
                                      // Handle save functionality
                                    },
                                    onLike: () {
                                      // Handle like functionality
                                    },
                                    onDelete: () {
                                      // Immediately remove the post from the list
                                      setState(() {
                                        posts.removeWhere(
                                          (p) => p.id == post.id,
                                        );
                                      });

                                      // Capture context before async operation
                                      final scaffoldMessenger =
                                          ScaffoldMessenger.of(context);

                                      // Also delete from Firestore
                                      _firestoreService
                                          .deletePost(post.id)
                                          .catchError((error) {
                                            if (mounted) {
                                              scaffoldMessenger.showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'Error deleting post: $error',
                                                  ),
                                                  backgroundColor: Colors.red,
                                                ),
                                              );
                                            }
                                          });

                                      // Show success message
                                      if (mounted) {
                                        scaffoldMessenger.showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Post deleted successfully',
                                            ),
                                            backgroundColor: Colors.green,
                                          ),
                                        );
                                      }
                                    },
                                  ),
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatFullDate(DateTime date) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${months[date.month - 1]} ${date.day}, ${date.year} at ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _confirmDeleteChallenge(BuildContext context) async {
    // Capture context and providers before async operations
    final navigator = Navigator.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final challengeProvider = Provider.of<ChallengeProvider>(
      context,
      listen: false,
    );

    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Challenge'),
        content: const Text(
          'Are you sure you want to delete this challenge? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      try {
        await challengeProvider.deleteChallenge(widget.challenge.id);

        if (mounted) {
          scaffoldMessenger.showSnackBar(
            const SnackBar(
              content: Text('Challenge deleted successfully'),
              backgroundColor: Colors.green,
            ),
          );
          navigator.pop(); // Go back to challenge list
        }
      } catch (e) {
        if (mounted) {
          scaffoldMessenger.showSnackBar(
            SnackBar(
              content: Text('Error deleting challenge: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _editChallenge() async {
    // Navigate to challenge creation/edit screen with current challenge data
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateChallengeScreen(
          challenge: widget.challenge, // Pass existing challenge for editing
          isEditing: true,
        ),
      ),
    );
  }
}
