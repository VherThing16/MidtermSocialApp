import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/theme.dart';
import '../models/post_model.dart';
import '../models/user_model.dart';
import '../models/challenge_model.dart';
import '../services/firestore_service.dart';
import '../services/follow_service.dart';
import '../services/local_image_service.dart';
import '../providers/auth_provider.dart';
import '../screens/profile/user_profile_screen.dart';
import 'dart:typed_data';

class PostCard extends StatefulWidget {
  final PostModel post;
  final VoidCallback onTap;
  final VoidCallback onSave;
  final VoidCallback? onLike;
  final VoidCallback? onDelete; // New callback for post deletion
  final bool isSaved;

  const PostCard({
    super.key,
    required this.post,
    required this.onTap,
    required this.onSave,
    this.onLike,
    this.onDelete,
    this.isSaved = false,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  final FirestoreService _firestoreService = FirestoreService();
  final FollowService _followService = FollowService();
  UserModel? _postUser;
  ChallengeModel? _challenge;
  bool _isFollowing = false;

  @override
  void initState() {
    super.initState();
    _loadPostUser();
    _loadChallengeData();
  }

  Future<void> _loadPostUser() async {
    try {
      UserModel? user = await _firestoreService.getUserData(widget.post.userId);
      if (mounted) {
        setState(() {
          _postUser = user;
        });
        _checkFollowStatus();
      }
    } catch (e) {
      // Handle error silently
    }
  }

  Future<void> _loadChallengeData() async {
    if (widget.post.challengeId.isEmpty) return;

    try {
      DocumentSnapshot challengeDoc = await FirebaseFirestore.instance
          .collection('challenges')
          .doc(widget.post.challengeId)
          .get();

      if (challengeDoc.exists && mounted) {
        setState(() {
          _challenge = ChallengeModel.fromFirestore(challengeDoc);
        });
      }
    } catch (e) {
      // Handle error silently
    }
  }

  Widget _buildProfilePicture(ThemeData theme) {
    // If user data hasn't loaded yet, show a loading indicator
    if (_postUser == null) {
      return Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: theme.primaryColor.withValues(alpha: 0.3),
          shape: BoxShape.circle,
        ),
        child: const CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      );
    }

    // Check local storage first (highest priority) for the post author
    return FutureBuilder<Uint8List?>(
      future: LocalImageService.getProfileImageForUser(_postUser?.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: theme.primaryColor.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: const CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          );
        }

        // If local image exists, use it
        if (snapshot.hasData && snapshot.data != null) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.memory(
              snapshot.data!,
              fit: BoxFit.cover,
              width: 40,
              height: 40,
            ),
          );
        }

        // Fallback to Firestore URL if no local image
        if (_postUser!.profileImageUrl.isNotEmpty) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: CachedNetworkImage(
              imageUrl: _postUser!.profileImageUrl,
              fit: BoxFit.cover,
              width: 40,
              height: 40,
              placeholder: (context, url) => Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: theme.primaryColor.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              errorWidget: (context, url, error) => Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: theme.primaryColor.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.person, color: Colors.white, size: 24),
              ),
            ),
          );
        }

        // Final fallback to user's initial
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: theme.primaryColor.withValues(alpha: 0.7),
            shape: BoxShape.circle,
          ),
          child: Text(
            _postUser!.username.isNotEmpty
                ? _postUser!.username.substring(0, 1).toUpperCase()
                : 'U',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      },
    );
  }

  Future<void> _checkFollowStatus() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null || _postUser == null) return;

    bool isFollowing = await _followService.isFollowing(
      authProvider.user!.uid,
      widget.post.userId,
    );

    if (mounted) {
      setState(() {
        _isFollowing = isFollowing;
      });
    }
  }

  Future<void> _showWhoLikedDialog() async {
    final theme = Theme.of(context);

    try {
      // Query all likes for this post
      QuerySnapshot likesSnapshot = await FirebaseFirestore.instance
          .collection('likes')
          .where('postId', isEqualTo: widget.post.id)
          .orderBy('likedAt', descending: true)
          .get();

      List<String> userIds = [];
      Map<String, String> userNames = {};

      // Get user data for each like
      for (DocumentSnapshot likeDoc in likesSnapshot.docs) {
        Map<String, dynamic> likeData = likeDoc.data() as Map<String, dynamic>;
        String userId = likeData['userId'];
        userIds.add(userId);

        // Get user data (with caching to avoid repeated queries)
        if (!userNames.containsKey(userId)) {
          try {
            DocumentSnapshot userDoc = await FirebaseFirestore.instance
                .collection('users')
                .doc(userId)
                .get();

            if (userDoc.exists) {
              Map<String, dynamic> userData =
                  userDoc.data() as Map<String, dynamic>;
              String username = userData['username'] ?? 'Unknown User';
              userNames[userId] = username;
            }
          } catch (e) {
            debugPrint('Error fetching user data for $userId: $e');
            userNames[userId] = 'Unknown User';
          }
        }
      }

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            'Users who liked this post',
            style: theme.textTheme.titleMedium,
          ),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: userIds.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.favorite_border,
                          size: 48,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.6,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text('No likes yet', style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: userIds.length,
                    itemBuilder: (context, index) {
                      String userId = userIds[index];
                      String username = userNames[userId] ?? 'Unknown User';

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: theme.primaryColor.withValues(
                            alpha: 0.1,
                          ),
                          child: Text(
                            username.isNotEmpty
                                ? username[0].toUpperCase()
                                : '?',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          username,
                          style: theme.textTheme.bodyMedium,
                        ),
                        onTap: () {
                          // Navigate to user profile
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => UserProfileScreen(
                                userId: userId,
                                username: username,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading likes: $e'),
            backgroundColor: theme.colorScheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: theme.cardColor,
      elevation: 0,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: double.infinity),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: theme.primaryColor,
                      child: _buildProfilePicture(theme),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () {
                                    // Navigate to user profile even if _postUser is not loaded yet
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => UserProfileScreen(
                                          userId: widget.post.userId,
                                          username:
                                              _postUser?.username ?? 'User',
                                        ),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    _postUser?.username ?? 'User',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          color:
                                              theme.brightness ==
                                                  Brightness.dark
                                              ? AppTheme.darkUsernameColor
                                              : AppTheme.lightUsernameColor,
                                          fontWeight: FontWeight.bold,
                                        ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (_postUser != null &&
                                  _shouldShowFollowButton())
                                _buildFollowButton(context),
                            ],
                          ),
                          Text(
                            _formatDate(widget.post.createdAt.toDate()),
                            style: theme.textTheme.bodySmall,
                          ),
                          if (_challenge != null) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.orange.withValues(alpha: 0.5),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.emoji_events,
                                    size: 12,
                                    color: Colors.orange,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _challenge!.title,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: Colors.orange,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        widget.isSaved ? Icons.bookmark : Icons.bookmark_border,
                        color: widget.isSaved
                            ? theme.primaryColor
                            : theme.unselectedWidgetColor,
                      ),
                      onPressed: widget.onSave,
                    ),
                    if (widget.post.challengeId.isNotEmpty && _canDeletePost())
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert, color: Colors.grey),
                        onSelected: (value) {
                          if (value == 'delete') {
                            _showDeleteDialog();
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem<String>(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete, color: Colors.red),
                                SizedBox(width: 8),
                                Text('Delete Post'),
                              ],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              if (widget.post.mediaType == 'image')
                CachedNetworkImage(
                  imageUrl: widget.post.mediaUrl,
                  fit: BoxFit.cover,
                  height: 300,
                  width: double.infinity,
                  placeholder: (context, url) => SizedBox(
                    height: 300,
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                  errorWidget: (context, url, error) => SizedBox(
                    height: 300,
                    child: const Icon(Icons.error, size: 64),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.post.caption.isNotEmpty)
                      Text(
                        widget.post.caption,
                        style: AppTheme.bodyStyle,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        // Like button - disabled for moderators
                        IconButton(
                          icon: Icon(
                            Icons.favorite_border,
                            color: _postUser?.isModerator == true
                                ? Colors.grey
                                : theme.primaryColor,
                            size: 20,
                          ),
                          onPressed: _postUser?.isModerator == true
                              ? null
                              : widget.onLike,
                        ),
                        const SizedBox(width: 4),
                        // Like count - clickable for non-moderators only
                        GestureDetector(
                          onTap: _postUser?.isModerator == true
                              ? null
                              : () {
                                  // Show who liked dialog
                                  _showWhoLikedDialog();
                                },
                          child: Text(
                            '${widget.post.likeCount}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: _postUser?.isModerator == true
                                  ? Colors.grey
                                  : theme.primaryColor,
                              decoration: _postUser?.isModerator == true
                                  ? null
                                  : TextDecoration.underline,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        // Save button - disabled for moderators
                        IconButton(
                          icon: Icon(
                            widget.isSaved
                                ? Icons.bookmark
                                : Icons.bookmark_border,
                            color: _postUser?.isModerator == true
                                ? Colors.grey
                                : (widget.isSaved
                                      ? theme.primaryColor
                                      : theme.unselectedWidgetColor),
                          ),
                          onPressed: _postUser?.isModerator == true
                              ? null
                              : widget.onSave,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${widget.post.saveCount}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: _postUser?.isModerator == true
                                ? Colors.grey
                                : null,
                          ),
                        ),
                      ],
                    ),
                    if (widget.post.challengeId.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: theme.primaryColor.withValues(alpha: 0.1),
                          border: Border.all(color: theme.primaryColor),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.emoji_events,
                              color: theme.primaryColor,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Challenge',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'now';
    }
  }

  bool _shouldShowFollowButton() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null || _postUser == null) return false;
    if (authProvider.user!.uid == widget.post.userId) return false;

    // Hide follow button if current user is a moderator
    if (authProvider.userModel?.isModerator == true) return false;

    // Hide follow button if post author is a moderator
    if (_postUser!.isModerator) return false;

    return true;
  }

  Widget _buildFollowButton(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: _toggleFollow,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: _isFollowing ? Colors.grey : theme.primaryColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          _isFollowing ? 'Following' : 'Follow',
          style: TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Future<void> _toggleFollow() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null) return;

    try {
      setState(() {
        _isFollowing = !_isFollowing;
      });

      if (_isFollowing) {
        await _followService.followUser(
          authProvider.user!.uid,
          widget.post.userId,
        );
      } else {
        await _followService.unfollowUser(
          authProvider.user!.uid,
          widget.post.userId,
        );
      }

      // Refresh auth provider data
      await authProvider.refreshUserData();
    } catch (e) {
      setState(() {
        _isFollowing = !_isFollowing; // Revert on error
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  bool _canDeletePost() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null) return false;

    // User can delete their own challenge posts
    if (authProvider.user!.uid == widget.post.userId) return true;

    // Moderators can delete any challenge post
    if (authProvider.userModel?.isModerator == true) return true;

    return false;
  }

  void _showDeleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Challenge Post'),
        content: const Text(
          'Are you sure you want to delete this challenge post? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog

              // Show loading indicator
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => const AlertDialog(
                  content: Row(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(width: 16),
                      Text('Deleting post...'),
                    ],
                  ),
                ),
              );

              try {
                // Delete the post
                await _firestoreService.deletePost(widget.post.id);

                // Close loading dialog
                if (mounted) Navigator.pop(context);

                // Call the delete callback to refresh the parent widget
                widget.onDelete?.call();

                // Show success message
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Post deleted successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                // Close loading dialog
                if (mounted) Navigator.pop(context);

                // Show error message
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error deleting post: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
