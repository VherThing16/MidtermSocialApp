import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:convert';
import '../../models/comment_model.dart';
import '../../models/user_model.dart';
import '../../services/firestore_service.dart';
import '../../services/local_image_service.dart';
import '../../core/theme.dart';
import '../../screens/profile/user_profile_screen.dart';
import 'dart:typed_data';

class CommentWidget extends StatefulWidget {
  final CommentModel comment;
  final UserModel? currentUser;
  final Function(String)? onReply;
  final Function()? onDelete;
  final bool isReply;

  const CommentWidget({
    super.key,
    required this.comment,
    this.currentUser,
    this.onReply,
    this.onDelete,
    this.isReply = false,
  });

  @override
  State<CommentWidget> createState() => _CommentWidgetState();
}

class _CommentWidgetState extends State<CommentWidget> {
  final FirestoreService _firestoreService = FirestoreService();
  bool _isLiked = false;
  int _likeCount = 0;
  bool _isLoading = false;
  UserModel? _commentUser;

  @override
  void initState() {
    super.initState();
    _likeCount = widget.comment.likeCount;
    _isLiked = widget.comment.likedBy.contains(widget.currentUser?.uid ?? '');
    _fetchCommentUser();
  }

  Future<void> _fetchCommentUser() async {
    try {
      UserModel? user = await _firestoreService.getUserData(
        widget.comment.userId,
      );
      if (mounted) {
        setState(() {
          _commentUser = user;
        });
      }
    } catch (e) {
      debugPrint('Error fetching comment user: $e');
    }
  }

  Future<void> _toggleLike() async {
    if (widget.currentUser == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      if (_isLiked) {
        await _firestoreService.unlikeComment(
          widget.comment.id,
          widget.currentUser!.uid,
        );
        setState(() {
          _isLiked = false;
          _likeCount = (_likeCount > 0) ? _likeCount - 1 : 0;
        });
      } else {
        await _firestoreService.likeComment(
          widget.comment.id,
          widget.currentUser!.uid,
        );
        setState(() {
          _isLiked = true;
          _likeCount++;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating like: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showMoreOptions() {
    final isCurrentUserModerator = widget.currentUser?.isModerator == true;
    final isCurrentUserOwner = widget.currentUser?.uid == widget.comment.userId;
    final isCommentFromModerator = widget.comment.isModerator;

    List<Widget> menuItems = [];

    // User POV on their own comment: Edit and Delete
    if (!isCurrentUserModerator && isCurrentUserOwner) {
      menuItems.addAll([
        ListTile(
          leading: const Icon(Icons.edit),
          title: const Text('Edit'),
          onTap: () {
            Navigator.pop(context);
            // TODO: Implement edit functionality
          },
        ),
        ListTile(
          leading: const Icon(Icons.delete, color: Colors.red),
          title: const Text('Delete'),
          onTap: () {
            Navigator.pop(context);
            widget.onDelete?.call();
          },
        ),
      ]);
    }
    // User POV on other users' comments: Report and Block (but not moderators)
    else if (!isCurrentUserModerator &&
        !isCurrentUserOwner &&
        !isCommentFromModerator) {
      menuItems.addAll([
        ListTile(
          leading: const Icon(Icons.flag, color: Colors.red),
          title: const Text('Report'),
          onTap: () {
            Navigator.pop(context);
            _showReportDialog();
          },
        ),
        ListTile(
          leading: const Icon(Icons.block, color: Colors.red),
          title: const Text('Block'),
          onTap: () {
            Navigator.pop(context);
            _showBlockDialog();
          },
        ),
      ]);
    }
    // Moderator POV on users' comments: Delete only
    else if (isCurrentUserModerator && !isCurrentUserOwner) {
      menuItems.add(
        ListTile(
          leading: const Icon(Icons.delete, color: Colors.red),
          title: const Text('Delete'),
          onTap: () {
            Navigator.pop(context);
            _deleteAsModerator();
          },
        ),
      );
    }
    // Moderator POV on their own comment: Edit and Delete
    else if (isCurrentUserModerator && isCurrentUserOwner) {
      menuItems.addAll([
        ListTile(
          leading: const Icon(Icons.edit),
          title: const Text('Edit'),
          onTap: () {
            Navigator.pop(context);
            // TODO: Implement edit functionality
          },
        ),
        ListTile(
          leading: const Icon(Icons.delete, color: Colors.red),
          title: const Text('Delete'),
          onTap: () {
            Navigator.pop(context);
            widget.onDelete?.call();
          },
        ),
      ]);
    }

    if (menuItems.isNotEmpty) {
      showModalBottomSheet(
        context: context,
        builder: (context) =>
            Column(mainAxisSize: MainAxisSize.min, children: menuItems),
      );
    }
  }

  void _deleteAsModerator() async {
    try {
      await _firestoreService.deleteCommentByModerator(widget.comment.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Comment deleted by moderator'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting comment: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _showReportDialog() {
    final TextEditingController reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report User'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Why are you reporting this user?'),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                hintText: 'Reason for reporting...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (reasonController.text.trim().isNotEmpty) {
                try {
                  await _firestoreService.reportUser(
                    reporterId: widget.currentUser!.uid,
                    reportedUserId: widget.comment.userId,
                    reason: reasonController.text.trim(),
                  );
                  Navigator.pop(context);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('User reported successfully'),
                        backgroundColor: AppTheme.successColor,
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error reporting user: $e'),
                        backgroundColor: AppTheme.errorColor,
                      ),
                    );
                  }
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Report'),
          ),
        ],
      ),
    );
  }

  void _showBlockDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Block User'),
        content: Text(
          'Are you sure you want to block ${widget.comment.username}? You won\'t see their comments anymore.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _firestoreService.blockUser(
                  widget.currentUser!.uid,
                  widget.comment.userId,
                );
                Navigator.pop(context);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('User blocked successfully'),
                      backgroundColor: AppTheme.successColor,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error blocking user: $e'),
                      backgroundColor: AppTheme.errorColor,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Block'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.comment.isDeleted) {
      return Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          '[This comment has been deleted]',
          style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      margin: EdgeInsets.only(bottom: 8, left: widget.isReply ? 32 : 0),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                child: FutureBuilder<Uint8List?>(
                  future: LocalImageService.getProfileImageForUser(
                    _commentUser?.uid,
                  ),
                  builder: (context, snapshot) {
                    // Check local storage first
                    if (snapshot.hasData && snapshot.data != null) {
                      return Image.memory(snapshot.data!, fit: BoxFit.cover);
                    }

                    // Fallback to Firestore URL or base64
                    if (_commentUser?.profileImageBase64 != null &&
                        _commentUser!.profileImageBase64!.isNotEmpty) {
                      return Image.memory(
                        base64Decode(_commentUser!.profileImageBase64!),
                        fit: BoxFit.cover,
                      );
                    }

                    if (_commentUser?.profileImageUrl != null &&
                        _commentUser!.profileImageUrl.isNotEmpty) {
                      return CachedNetworkImage(
                        imageUrl: _commentUser!.profileImageUrl,
                        fit: BoxFit.cover,
                      );
                    }

                    // Final fallback to initial
                    return Text(
                      _commentUser?.username.substring(0, 1).toUpperCase() ??
                          'U',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => UserProfileScreen(
                              userId: widget.comment.userId,
                              username: widget.comment.username,
                            ),
                          ),
                        );
                      },
                      child: Text(
                        widget.comment.username,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppTheme.darkUsernameColor
                              : AppTheme.lightUsernameColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatTimestamp(widget.comment.createdAt),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              // Show options menu based on user roles
              if (!widget.comment.isModerator ||
                  (widget.currentUser?.isModerator == true &&
                      widget.comment.isModerator))
                IconButton(
                  icon: const Icon(Icons.more_horiz, size: 20),
                  onPressed: _showMoreOptions,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            widget.comment.content,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                icon: Icon(
                  _isLiked ? Icons.favorite : Icons.favorite_border,
                  color: _isLiked ? Colors.red : null,
                  size: 20,
                ),
                onPressed: _isLoading ? null : _toggleLike,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
              if (_likeCount > 0)
                Text(
                  '$_likeCount',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (widget.onReply != null) ...[
                const SizedBox(width: 16),
                TextButton.icon(
                  onPressed: () => widget.onReply?.call(widget.comment.id),
                  icon: const Icon(Icons.reply, size: 16),
                  label: const Text('Reply'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(Timestamp timestamp) {
    DateTime dateTime = timestamp.toDate();
    DateTime now = DateTime.now();
    Duration difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}
