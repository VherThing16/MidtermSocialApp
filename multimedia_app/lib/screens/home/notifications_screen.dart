import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/notification_model.dart';
import '../../models/post_model.dart';
import '../../core/constants.dart';
import '../../providers/notification_provider.dart';
import '../profile/user_profile_screen.dart';
import '../home/post_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    _markAllAsRead();
  }

  Future<void> _handleNotificationTap(NotificationModel notification) async {
    switch (notification.type) {
      case 'follow':
        // Navigate to user profile
        final senderSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(notification.senderId)
            .get();

        if (senderSnapshot.exists && mounted) {
          final senderData = senderSnapshot.data() as Map<String, dynamic>;
          final username = senderData['username'] ?? 'Unknown';

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => UserProfileScreen(
                userId: notification.senderId,
                username: username,
              ),
            ),
          );
        }
        break;

      case 'like':
      case 'comment':
      case 'save':
        // Navigate to post
        if (notification.postId != null) {
          final postSnapshot = await FirebaseFirestore.instance
              .collection('posts')
              .doc(notification.postId)
              .get();

          if (postSnapshot.exists && mounted) {
            final post = PostModel.fromFirestore(postSnapshot);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PostDetailScreen(post: post),
              ),
            );
          }
        }
        break;

      case 'system':
        // System notifications - no navigation needed
        break;

      default:
        break;
    }
  }

  Future<void> _markAllAsRead() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final unreadNotifications = await FirebaseFirestore.instance
        .collection(AppConstants.notificationsCollection)
        .where('userId', isEqualTo: user.uid)
        .where('isRead', isEqualTo: false)
        .get();

    if (unreadNotifications.docs.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();
    for (final doc in unreadNotifications.docs) {
      batch.update(doc.reference, {'isRead': true});
    }

    await batch.commit();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in to view notifications')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        actions: [
          Consumer<NotificationProvider>(
            builder: (context, notificationProvider, child) {
              if (notificationProvider.unreadCount > 0) {
                return TextButton(
                  onPressed: () => notificationProvider.markAllAsRead(),
                  child: const Text('Mark all as read'),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: Consumer<NotificationProvider>(
        builder: (context, notificationProvider, child) {
          if (notificationProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (notificationProvider.errorMessage != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Error: ${notificationProvider.errorMessage}'),
                  ElevatedButton(
                    onPressed: () => notificationProvider.fetchNotifications(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final notifications = notificationProvider.notifications;

          if (notifications.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_off, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No notifications yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notification = notifications[index];
              return _NotificationTile(
                notification: notification,
                onTap: () async {
                  // Mark as read when tapped
                  if (!notification.isRead) {
                    notificationProvider.markAsRead(notification.id!);
                  }
                  // Navigate to relevant content based on notification type
                  await _handleNotificationTap(notification);
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _NotificationTile extends StatefulWidget {
  final NotificationModel notification;
  final VoidCallback? onTap;

  const _NotificationTile({required this.notification, this.onTap});

  @override
  State<_NotificationTile> createState() => _NotificationTileState();
}

class _NotificationTileState extends State<_NotificationTile> {
  String? _senderUsername;
  bool _isLoadingUsername = true;

  @override
  void initState() {
    super.initState();
    _fetchSenderUsername();
  }

  Future<void> _fetchSenderUsername() async {
    try {
      final senderSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.notification.senderId)
          .get();

      if (senderSnapshot.exists && mounted) {
        final senderData = senderSnapshot.data() as Map<String, dynamic>;
        setState(() {
          _senderUsername = senderData['username'] ?? 'Someone';
          _isLoadingUsername = false;
        });
      } else if (mounted) {
        setState(() {
          _senderUsername = 'Someone';
          _isLoadingUsername = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _senderUsername = 'Someone';
          _isLoadingUsername = false;
        });
      }
    }
  }

  IconData _getNotificationIcon() {
    switch (widget.notification.type) {
      case 'like':
        return Icons.favorite;
      case 'comment':
        return Icons.comment;
      case 'reply':
        return Icons.reply;
      case 'save':
        return Icons.bookmark;
      case 'follow':
        return Icons.person_add;
      case 'system':
        return Icons.announcement;
      default:
        return Icons.notifications;
    }
  }

  Color _getNotificationColor() {
    switch (widget.notification.type) {
      case 'like':
        return Colors.red;
      case 'comment':
        return Colors.blue;
      case 'reply':
        return Colors.purple;
      case 'save':
        return Colors.orange;
      case 'follow':
        return Colors.green;
      case 'system':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  String _getNotificationTitle() {
    if (_isLoadingUsername) {
      return widget.notification.title;
    }

    final username = _senderUsername ?? 'Someone';

    switch (widget.notification.type) {
      case 'like':
        return '$username liked your post';
      case 'comment':
        return '$username commented on your post';
      case 'save':
        return '$username saved your post';
      case 'follow':
        return '$username started following you';
      case 'system':
        return widget.notification.title;
      default:
        return widget.notification.title;
    }
  }

  String _getNotificationBody() {
    if (_isLoadingUsername) {
      return widget.notification.body;
    }

    switch (widget.notification.type) {
      case 'like':
        return 'Tap to see the post';
      case 'comment':
        return 'Tap to see the comment';
      case 'save':
        return 'Tap to see the post';
      case 'follow':
        return 'Tap to see their profile';
      case 'system':
        return widget.notification.body;
      default:
        return widget.notification.body;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: widget.notification.isRead
            ? Theme.of(context).cardColor
            : Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: widget.notification.isRead
            ? null
            : Border(
                left: BorderSide(
                  color: Theme.of(context).colorScheme.primary,
                  width: 3,
                ),
              ),
      ),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: _getNotificationColor().withValues(alpha: 0.2),
            child: Icon(_getNotificationIcon(), color: _getNotificationColor()),
          ),
          title: Text(
            _getNotificationTitle(),
            style: TextStyle(
              fontWeight: widget.notification.isRead
                  ? FontWeight.normal
                  : FontWeight.bold,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_getNotificationBody()),
              const SizedBox(height: 4),
              Text(
                _formatTimestamp(widget.notification.createdAt),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.grey),
              ),
            ],
          ),
          isThreeLine: true,
        ),
      ),
    );
  }

  String _formatTimestamp(Timestamp timestamp) {
    final now = DateTime.now();
    final notificationTime = timestamp.toDate();
    final difference = now.difference(notificationTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${notificationTime.day}/${notificationTime.month}/${notificationTime.year}';
    }
  }
}
