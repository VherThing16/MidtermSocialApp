import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:video_player/video_player.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:image_downloader/image_downloader.dart';
import 'dart:typed_data';
import '../../providers/auth_provider.dart';
import '../../providers/saved_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/moderator_provider.dart';
import '../../core/theme.dart';
import '../../models/post_model.dart';
import '../../models/user_model.dart';
import '../../models/comment_model.dart';
import '../../services/firestore_service.dart';
import '../../services/local_image_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/comment_widget.dart';
import '../profile/user_profile_screen.dart';

class PostDetailScreen extends StatefulWidget {
  final PostModel post;

  const PostDetailScreen({super.key, required this.post});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final NotificationService _notificationService = NotificationService();
  UserModel? _postUser;
  bool _isLoading = false;
  bool _isLiked = false;
  int _currentLikeCount = 0;
  int _currentSaveCount = 0;
  int _currentCommentCount = 0;

  // Comment related state
  List<CommentModel> _comments = [];
  Map<String, List<CommentModel>> _replies = {};
  bool _showComments = false;
  bool _isLoadingComments = false;
  final TextEditingController _commentController = TextEditingController();
  String? _replyingToCommentId;
  bool _isPostingComment = false;

  @override
  void initState() {
    super.initState();
    _loadPostUser();
    // Initialize like state based on current user's actual like status
    _initializeLikeState();
    // Initialize local counts from the post
    _currentLikeCount = widget.post.likeCount;
    _currentSaveCount = widget.post.saveCount;
    _currentCommentCount = widget.post.commentCount;
    // Initialize saved provider
    _initializeSavedState();
  }

  Future<void> _initializeSavedState() async {
    final savedProvider = Provider.of<SavedProvider>(context, listen: false);
    await savedProvider.fetchSavedPosts();

    // Update save count based on actual saved state
    if (mounted) {
      setState(() {
        if (savedProvider.isSaved(widget.post.id)) {
          _currentSaveCount = widget.post.saveCount > 0
              ? widget.post.saveCount
              : 1;
        } else {
          _currentSaveCount = widget.post.saveCount;
        }
      });
    }
  }

  Future<void> _initializeLikeState() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null) return;

    // Defer setState if we're in the middle of build
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      try {
        // Check if user has already liked this post by querying their User data
        UserModel? currentUser = await _firestoreService.getUserData(
          authProvider.user!.uid,
        );
        if (currentUser != null) {
          // Check if this post ID is in the user's liked posts
          // For now, we'll use a simple approach - in a real app you'd have a dedicated likes collection
          bool hasLiked = await _checkIfUserLikedPost(
            authProvider.user!.uid,
            widget.post.id,
          );

          if (mounted) {
            setState(() {
              _isLiked = hasLiked;
            });
          }
        }
      } catch (e) {
        debugPrint('Error initializing like state: $e');
        if (mounted) {
          setState(() {
            _isLiked = false;
          });
        }
      }
    });
  }

  Future<bool> _checkIfUserLikedPost(String userId, String postId) async {
    try {
      return await _firestoreService.isPostLikedByUser(userId, postId);
    } catch (e) {
      debugPrint('Error checking like status: $e');
      return false;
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
          content: Container(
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

  Future<void> _loadPostUser() async {
    setState(() {
      _isLoading = true;
    });

    try {
      debugPrint('Loading user data for post userId: ${widget.post.userId}');
      UserModel? user = await _firestoreService.getUserData(widget.post.userId);
      debugPrint('User data loaded: ${user?.username ?? "NULL"}');
      setState(() {
        _postUser = user;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading post user: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        automaticallyImplyLeading:
            false, // Disable automatic to add custom back button
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pushNamedAndRemoveUntil(
            context,
            '/home',
            (route) => false,
          ),
        ),
        title: null,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Media content
                  _buildMediaContent(),

                  // Interaction icons and save button
                  _buildInteractionBar(),

                  // User profile section
                  _buildUserProfileSection(),

                  // Caption and comments section
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.post.caption.isNotEmpty)
                          Text(
                            widget.post.caption,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        const SizedBox(height: 16),

                        // Comments section (always visible when loaded)
                        if (_showComments) _buildCommentsSection(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: authProvider.userModel?.uid == widget.post.userId
          ? Container(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton(
                onPressed: () async {
                  bool? confirm = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Delete Post'),
                      content: const Text(
                        'Are you sure you want to delete this post?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );

                  if (confirm == true) {
                    final scaffoldContext = context;
                    try {
                      await _firestoreService.deletePost(widget.post.id);
                      if (mounted) {
                        ScaffoldMessenger.of(scaffoldContext).showSnackBar(
                          const SnackBar(
                            content: Text('Post deleted successfully'),
                            backgroundColor: AppTheme.successColor,
                          ),
                        );
                        // Navigate to home screen and clear navigation stack
                        Navigator.of(
                          scaffoldContext,
                        ).pushNamedAndRemoveUntil('/home', (route) => false);
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(scaffoldContext).showSnackBar(
                          SnackBar(
                            content: Text('Error deleting post: $e'),
                            backgroundColor: AppTheme.errorColor,
                          ),
                        );
                      }
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.errorColor,
                ),
                child: const Text('Delete Post'),
              ),
            )
          : null,
    );
  }

  Future<void> _toggleLike() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null) return;

    final wasLiked = _isLiked;
    setState(() {
      _isLiked = !_isLiked;
      if (_isLiked) {
        _currentLikeCount++;
      } else {
        _currentLikeCount = (_currentLikeCount > 0) ? _currentLikeCount - 1 : 0;
      }
    });

    try {
      if (_isLiked) {
        await _firestoreService.likePost(widget.post.id);
        // Create notification for post owner
        await _notificationService.createLikeNotification(
          widget.post.id,
          authProvider.user!.uid,
        );
      } else {
        await _firestoreService.unlikePost(widget.post.id);
      }

      // Refresh the post data to get the updated like count from Firestore
      await _refreshPostData();
    } catch (e) {
      // Revert the state if the operation fails
      setState(() {
        _isLiked = wasLiked;
        if (_isLiked) {
          _currentLikeCount--;
        } else {
          _currentLikeCount++;
        }
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating like: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _refreshPostData() async {
    try {
      DocumentSnapshot postDoc = await _firestoreService.getPostById(
        widget.post.id,
      );
      if (postDoc.exists && mounted) {
        PostModel updatedPost = PostModel.fromFirestore(postDoc);
        setState(() {
          _currentLikeCount = updatedPost.likeCount;
        });
      }
    } catch (e) {
      debugPrint('Error refreshing post data: $e');
    }
  }

  Widget _buildMediaContent() {
    if (widget.post.mediaType == 'image') {
      return CachedNetworkImage(
        imageUrl: widget.post.mediaUrl,
        fit: BoxFit.cover,
        width: double.infinity,
        placeholder: (context, url) =>
            const Center(child: CircularProgressIndicator()),
        errorWidget: (context, url, error) => const Icon(Icons.error, size: 64),
      );
    } else if (widget.post.mediaType == 'video') {
      return SizedBox(
        height: 300,
        width: double.infinity,
        child: VideoPlayerWidget(videoUrl: widget.post.mediaUrl),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildInteractionBar() {
    final savedProvider = Provider.of<SavedProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final isCurrentUserPostOwner =
        authProvider.userModel?.uid == widget.post.userId;
    final isModerator = authProvider.userModel?.isModerator == true;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        children: [
          // Like button with count
          Row(
            children: [
              IconButton(
                icon: Icon(
                  _isLiked ? Icons.favorite : Icons.favorite_border,
                  color: _isLiked
                      ? Colors.red
                      : (authProvider.userModel?.isModerator == true
                            ? Colors.grey
                            : null),
                ),
                onPressed: authProvider.userModel?.isModerator == true
                    ? null
                    : _toggleLike,
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: authProvider.userModel?.isModerator == true
                    ? null
                    : _showWhoLikedDialog,
                child: Text(
                  '$_currentLikeCount',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: authProvider.userModel?.isModerator == true
                        ? Colors.grey
                        : Theme.of(context).brightness == Brightness.dark
                        ? Colors.white.withOpacity(0.9)
                        : Theme.of(context).primaryColor,
                    decoration: authProvider.userModel?.isModerator == true
                        ? null
                        : TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(width: 16),

          // Comment button with count
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chat_bubble_outline),
                onPressed: _toggleComments,
              ),
              if (_currentCommentCount > 0)
                Text(
                  '$_currentCommentCount',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
            ],
          ),

          const SizedBox(width: 16),

          // More options with menu
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz),
            onSelected: (String value) {
              switch (value) {
                case 'download':
                  _downloadImage();
                  break;
                case 'share_pin':
                  _sharePin();
                  break;
                case 'moderator_delete':
                  _showModeratorActionDialog('delete');
                  break;
                case 'moderator_suspend':
                  _showModeratorActionDialog('suspend');
                  break;
                case 'moderator_restore':
                  _restorePost();
                  break;
              }
            },
            itemBuilder: (BuildContext context) {
              List<PopupMenuEntry<String>> items = [
                const PopupMenuItem<String>(
                  value: 'download',
                  child: Row(
                    children: [
                      Icon(Icons.download),
                      SizedBox(width: 8),
                      Text('Download Image'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'share_pin',
                  child: Row(
                    children: [
                      Icon(Icons.push_pin),
                      SizedBox(width: 8),
                      Text('Share Pin'),
                    ],
                  ),
                ),
              ];

              // Add moderator options
              if (isModerator && !isCurrentUserPostOwner) {
                if (widget.post.isActive) {
                  items.add(
                    const PopupMenuItem<String>(
                      value: 'moderator_suspend',
                      child: Row(
                        children: [
                          Icon(Icons.pause, color: Colors.orange),
                          SizedBox(width: 8),
                          Text(
                            'Suspend Post',
                            style: TextStyle(color: Colors.orange),
                          ),
                        ],
                      ),
                    ),
                  );
                  items.add(
                    const PopupMenuItem<String>(
                      value: 'moderator_delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete, color: Colors.red),
                          SizedBox(width: 8),
                          Text(
                            'Delete Post',
                            style: TextStyle(color: Colors.red),
                          ),
                        ],
                      ),
                    ),
                  );
                } else if (widget.post.isSuspended || widget.post.isDeleted) {
                  items.add(
                    const PopupMenuItem<String>(
                      value: 'moderator_restore',
                      child: Row(
                        children: [
                          Icon(Icons.restore, color: Colors.green),
                          SizedBox(width: 8),
                          Text(
                            'Restore Post',
                            style: TextStyle(color: Colors.green),
                          ),
                        ],
                      ),
                    ),
                  );
                }
              }

              return items;
            },
          ),

          const Spacer(),

          // Save button - disabled for moderators
          ElevatedButton(
            onPressed: authProvider.userModel?.isModerator == true
                ? null
                : _toggleSave,
            style: ElevatedButton.styleFrom(
              backgroundColor: authProvider.userModel?.isModerator == true
                  ? Colors.grey
                  : Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            ),
            child: Text(
              savedProvider.isSaved(widget.post.id) ? 'Saved' : 'Save',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserProfileSection() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          // Profile picture
          GestureDetector(
            onTap: () {
              // Navigate to user profile even if _postUser is not loaded yet
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => UserProfileScreen(
                    userId: widget.post.userId,
                    username: _postUser?.username ?? 'User',
                  ),
                ),
              );
            },
            child: FutureBuilder<Uint8List?>(
              future: LocalImageService.getProfileImageForUser(
                widget.post.userId,
              ),
              builder: (context, snapshot) {
                // Check local storage first
                if (snapshot.hasData && snapshot.data != null) {
                  return CircleAvatar(
                    radius: 20,
                    backgroundImage: MemoryImage(snapshot.data!),
                    child: null,
                  );
                }

                // Fallback to Firestore URL
                return CircleAvatar(
                  radius: 20,
                  backgroundImage: _postUser?.profileImageUrl != null
                      ? CachedNetworkImageProvider(_postUser!.profileImageUrl)
                      : null,
                  child: _postUser?.profileImageUrl == null
                      ? Text(
                          _postUser?.username.substring(0, 1).toUpperCase() ??
                              'U',
                          style: const TextStyle(color: Colors.white),
                        )
                      : null,
                );
              },
            ),
          ),

          const SizedBox(width: 12),

          // Username and display name
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () {
                    // Navigate to user profile even if _postUser is not loaded yet
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => UserProfileScreen(
                          userId: widget.post.userId,
                          username: _postUser?.username ?? 'User',
                        ),
                      ),
                    );
                  },
                  child: Text(
                    _postUser?.username ?? 'valpops',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppTheme.darkUsernameColor
                          : AppTheme.lightUsernameColor,
                    ),
                  ),
                ),
                Text(
                  _postUser?.bio ?? 'nayeon',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentsSection() {
    final authProvider = Provider.of<AuthProvider>(context);

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Comment input
          if (authProvider.user != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    decoration: InputDecoration(
                      hintText: 'Add a comment...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide(
                          color: Theme.of(
                            context,
                          ).colorScheme.outline.withValues(alpha: 0.2),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide(
                          color: Theme.of(
                            context,
                          ).colorScheme.outline.withValues(alpha: 0.2),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide(color: AppTheme.primaryColor),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                    ),
                    maxLines: null,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _postComment(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: _isPostingComment
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                  onPressed: _isPostingComment ? null : _postComment,
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 24), // Spacing between input and comments
          // Comments list
          if (_isLoadingComments)
            const Center(child: CircularProgressIndicator())
          else if (_comments.isEmpty)
            const Text(
              'No comments yet. Be the first to comment!',
              style: TextStyle(color: Colors.grey),
            )
          else
            Column(
              children: _comments.map((comment) {
                final replies = _replies[comment.id] ?? [];
                final isReplyingToThis = _replyingToCommentId == comment.id;

                return Column(
                  children: [
                    CommentWidget(
                      comment: comment,
                      currentUser: authProvider.userModel,
                      onReply: _replyToComment,
                      onDelete: () => _deleteComment(comment.id),
                    ),

                    // Reply input field when replying to this comment
                    if (isReplyingToThis && authProvider.user != null) ...[
                      Container(
                        margin: const EdgeInsets.only(
                          left: 32,
                          top: 8,
                          bottom: 8,
                        ),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).colorScheme.primaryContainer.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Theme.of(
                              context,
                            ).colorScheme.primary.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.reply, size: 16),
                                const SizedBox(width: 8),
                                const Text('Replying to comment'),
                                const Spacer(),
                                IconButton(
                                  icon: const Icon(Icons.close, size: 16),
                                  onPressed: () {
                                    setState(() {
                                      _replyingToCommentId = null;
                                    });
                                  },
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 24,
                                    minHeight: 24,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _commentController,
                                    decoration: InputDecoration(
                                      hintText: 'Write a reply...',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary
                                              .withValues(alpha: 0.3),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary
                                              .withValues(alpha: 0.3),
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: AppTheme.primaryColor,
                                          width: 2,
                                        ),
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                      fillColor: Theme.of(
                                        context,
                                      ).colorScheme.surface,
                                      filled: true,
                                    ),
                                    maxLines: null,
                                    textInputAction: TextInputAction.send,
                                    onSubmitted: (_) => _postComment(),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: _isPostingComment
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.send),
                                  onPressed: _isPostingComment
                                      ? null
                                      : _postComment,
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppTheme.primaryColor
                                        .withValues(alpha: 0.8),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    minimumSize: const Size(32, 32),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Show replies
                    if (replies.isNotEmpty)
                      ...replies.map(
                        (reply) => CommentWidget(
                          comment: reply,
                          currentUser: authProvider.userModel,
                          onReply: _replyToComment,
                          onDelete: () => _deleteComment(reply.id),
                          isReply: true,
                        ),
                      ),
                  ],
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Future<void> _toggleSave() async {
    final savedProvider = Provider.of<SavedProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    if (authProvider.user == null) return;

    final wasSaved = savedProvider.isSaved(widget.post.id);
    setState(() {
      if (wasSaved) {
        _currentSaveCount = (_currentSaveCount > 0) ? _currentSaveCount - 1 : 0;
      } else {
        _currentSaveCount++;
      }
    });

    try {
      await savedProvider.toggleSave(widget.post.id);
    } catch (e) {
      // Revert the state if the operation fails
      setState(() {
        if (wasSaved) {
          _currentSaveCount++;
        } else {
          _currentSaveCount = (_currentSaveCount > 0)
              ? _currentSaveCount - 1
              : 0;
        }
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating save: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _downloadImage() async {
    if (widget.post.mediaType != 'image') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Download is only available for images'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    try {
      if (kIsWeb) {
        // For web: create download link
        // TODO: Implement web download functionality
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Web download not implemented yet'),
            backgroundColor: AppTheme.warningColor,
          ),
        );
      } else {
        // For mobile: use image_downloader
        var downloadedFile = await ImageDownloader.downloadImage(
          widget.post.mediaUrl,
          destination: AndroidDestinationType.directoryPictures,
        );

        if (downloadedFile != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Image saved to gallery!'),
              backgroundColor: AppTheme.successColor,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to download image'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error downloading image: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  } // Closing brace for _downloadImage function

  Future<void> _sharePin() async {
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    if (authProvider.user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please sign in to share pins'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    // Show share dialog with chat history
    _showShareDialog(chatProvider);
  }

  void _showShareDialog(ChatProvider chatProvider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: Theme.of(context).dividerColor,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                  const Expanded(
                    child: Text(
                      'Share Pin',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),

            // Post preview
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Theme.of(
                    context,
                  ).colorScheme.outline.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  // Post thumbnail
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.grey[300],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: widget.post.mediaType == 'image'
                          ? CachedNetworkImage(
                              imageUrl: widget.post.mediaUrl,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => const Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              errorWidget: (context, url, error) =>
                                  const Icon(Icons.error),
                            )
                          : const Icon(Icons.play_arrow, size: 24),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Post info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Post by ${_postUser?.username ?? 'Unknown'}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.post.caption.isNotEmpty
                              ? widget.post.caption.length > 30
                                    ? '${widget.post.caption.substring(0, 30)}...'
                                    : widget.post.caption
                              : 'No caption',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: 0.7),
                              ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Chat list
            Expanded(
              child: FutureBuilder<List<DocumentSnapshot>>(
                future: chatProvider.getChatList(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(
                      child: Text(
                        'No chat history found\nStart a conversation to share pins',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    );
                  }

                  List<DocumentSnapshot> chatDocs = snapshot.data!;
                  return ListView.builder(
                    itemCount: chatDocs.length,
                    itemBuilder: (context, index) {
                      final chatDoc = chatDocs[index];
                      final chatData = chatDoc.data() as Map<String, dynamic>;
                      final authProvider = Provider.of<AuthProvider>(
                        context,
                        listen: false,
                      );
                      final participants = List<String>.from(
                        chatData['participants'] ?? [],
                      );
                      final otherUserId = participants.firstWhere(
                        (id) => id != authProvider.user!.uid,
                        orElse: () => '',
                      );

                      if (otherUserId.isEmpty) return const SizedBox.shrink();

                      return FutureBuilder<DocumentSnapshot>(
                        future: FirebaseFirestore.instance
                            .collection('users')
                            .doc(otherUserId)
                            .get(),
                        builder: (context, userSnapshot) {
                          if (!userSnapshot.hasData ||
                              !userSnapshot.data!.exists) {
                            return const SizedBox.shrink();
                          }

                          final userData =
                              userSnapshot.data!.data() as Map<String, dynamic>;
                          final username = userData['username'] ?? 'Unknown';
                          final profileImageUrl =
                              userData['profileImageUrl'] ?? '';

                          return ListTile(
                            leading: FutureBuilder<Uint8List?>(
                              future: LocalImageService.getProfileImageForUser(
                                otherUserId,
                              ),
                              builder: (context, snapshot) {
                                // Check local storage first
                                if (snapshot.hasData && snapshot.data != null) {
                                  return CircleAvatar(
                                    backgroundImage: MemoryImage(
                                      snapshot.data!,
                                    ),
                                    child: null,
                                  );
                                }

                                // Fallback to Firestore URL
                                return CircleAvatar(
                                  backgroundImage: profileImageUrl.isNotEmpty
                                      ? CachedNetworkImageProvider(
                                          profileImageUrl,
                                        )
                                      : null,
                                  child: profileImageUrl.isEmpty
                                      ? Text(
                                          username
                                              .substring(0, 1)
                                              .toUpperCase(),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        )
                                      : null,
                                );
                              },
                            ),
                            title: Text(username),
                            subtitle: Text(
                              chatData['lastMessage']?.toString().isNotEmpty ==
                                      true
                                  ? chatData['lastMessage'].length > 30
                                        ? '${chatData['lastMessage'].substring(0, 30)}...'
                                        : chatData['lastMessage']
                                  : 'No messages yet',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withValues(alpha: 0.7),
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => _sharePinToUser(chatDoc.id, username),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sharePinToUser(String chatId, String username) async {
    try {
      final chatProvider = Provider.of<ChatProvider>(context, listen: false);

      // Send the pin as a message
      await chatProvider.sendMessage(
        chatId,
        '📌 Shared a pin: ${widget.post.caption.isNotEmpty ? widget.post.caption : 'Check out this post!'}\n\n[Post ID: ${widget.post.id}]',
        'text',
      );

      Navigator.pop(context); // Close the share dialog

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pin shared with $username'),
          backgroundColor: AppTheme.successColor,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error sharing pin: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  // Comment related methods
  void _toggleComments() {
    setState(() {
      _showComments = !_showComments;
      if (_showComments && _comments.isEmpty) {
        _loadComments();
      }
    });
  }

  Future<void> _loadComments() async {
    setState(() {
      _isLoadingComments = true;
    });

    try {
      List<DocumentSnapshot> commentDocs = await _firestoreService.getComments(
        widget.post.id,
      );
      List<CommentModel> comments = commentDocs
          .map((doc) => CommentModel.fromFirestore(doc))
          .where((comment) => !comment.isDeleted)
          .toList();

      // Load replies for each comment
      Map<String, List<CommentModel>> replies = {};
      for (var comment in comments) {
        if (comment.replies.isNotEmpty) {
          List<DocumentSnapshot> replyDocs = await _firestoreService.getReplies(
            comment.id,
          );
          replies[comment.id] = replyDocs
              .map((doc) => CommentModel.fromFirestore(doc))
              .where((reply) => !reply.isDeleted)
              .toList();
        }
      }

      if (mounted) {
        setState(() {
          _comments = comments;
          _replies = replies;
          _isLoadingComments = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingComments = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading comments: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _postComment() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null || _commentController.text.trim().isEmpty)
      return;

    setState(() {
      _isPostingComment = true;
    });

    try {
      String commentId = await _firestoreService.createComment(
        postId: widget.post.id,
        userId: authProvider.user!.uid,
        username: authProvider.userModel?.username ?? 'Anonymous',
        userProfileImage: authProvider.userModel?.profileImageUrl ?? '',
        content: _commentController.text.trim(),
        parentCommentId: _replyingToCommentId,
        isModerator: authProvider.userModel?.isModerator ?? false,
      );

      // Clear the comment field
      _commentController.clear();

      // Cancel reply if we were replying
      if (_replyingToCommentId != null) {
        setState(() {
          _replyingToCommentId = null;
        });
      }

      // Increment comment count for top-level comments
      if (_replyingToCommentId == null) {
        setState(() {
          _currentCommentCount++;
        });
        // Create notification for post owner
        await _notificationService.createCommentNotification(
          widget.post.id,
          authProvider.user!.uid,
        );
      } else {
        // Create notification for parent comment owner
        await _notificationService.createReplyNotification(
          widget.post.id,
          authProvider.user!.uid,
          _replyingToCommentId!,
        );
      }

      // Reload comments
      await _loadComments();

      // Comment posted silently - no notification needed
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error posting comment: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPostingComment = false;
        });
      }
    }
  }

  void _replyToComment(String commentId) {
    setState(() {
      _replyingToCommentId = commentId;
    });
    // Focus on the comment input
    FocusScope.of(context).requestFocus(FocusNode());
  }

  Future<void> _deleteComment(String commentId) async {
    try {
      await _firestoreService.deleteComment(commentId);
      await _loadComments();
      // Comment deleted silently - no notification needed
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting comment: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  void _showModeratorActionDialog(String actionType) {
    final TextEditingController reasonController = TextEditingController();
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
                controller: reasonController,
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
                if (reasonController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please provide a reason')),
                  );
                  return;
                }

                Navigator.pop(context);
                reasonController.clear();

                final moderatorProvider = Provider.of<ModeratorProvider>(
                  context,
                  listen: false,
                );

                if (actionType == 'suspend') {
                  await moderatorProvider.suspendPost(
                    widget.post.id,
                    widget.post.userId,
                    reasonController.text.trim(),
                  );
                } else {
                  await moderatorProvider.deletePost(
                    widget.post.id,
                    widget.post.userId,
                    reasonController.text.trim(),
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
                    // Navigate back to refresh the post list
                    Navigator.of(
                      context,
                    ).pushNamedAndRemoveUntil('/home', (route) => false);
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

  Future<void> _restorePost() async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore Post'),
        content: const Text('Are you sure you want to restore this post?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final moderatorProvider = Provider.of<ModeratorProvider>(
        context,
        listen: false,
      );

      await moderatorProvider.restorePost(widget.post.id, widget.post.userId);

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
              content: Text('Post restored successfully'),
              backgroundColor: Colors.green,
            ),
          );
          // Navigate back to refresh the post list
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil('/home', (route) => false);
        }
      }
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }
}

class VideoPlayerWidget extends StatefulWidget {
  final String videoUrl;

  const VideoPlayerWidget({super.key, required this.videoUrl});

  @override
  State<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))
      ..initialize().then((_) {
        setState(() {
          _isInitialized = true;
        });
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }

    return AspectRatio(
      aspectRatio: _controller.value.aspectRatio,
      child: VideoPlayer(_controller),
    );
  }
}
