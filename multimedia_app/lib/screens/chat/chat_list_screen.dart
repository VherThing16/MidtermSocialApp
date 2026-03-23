import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/chat_provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/theme.dart';
import 'chat_screen.dart';
import 'report_screen.dart';

class ChatListScreen extends StatefulWidget {
  final String? initialChatId;
  final String? targetUserId;
  final String? targetUsername;

  const ChatListScreen({
    super.key,
    this.initialChatId,
    this.targetUserId,
    this.targetUsername,
  });

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  bool _isLoading = false;
  List<DocumentSnapshot> _chats = [];
  int _unreadCount = 0;
  Stream<QuerySnapshot>? _chatsStream;
  Map<String, List<DocumentSnapshot>> _chatHistories =
      {}; // Store recent messages for each chat

  String _getOtherUserId(DocumentSnapshot chatDoc) {
    List<dynamic> participants = List<dynamic>.from(
      chatDoc.get('participants'),
    );
    String currentUserId = Provider.of<AuthProvider>(
      context,
      listen: false,
    ).user!.uid;

    for (String participant in participants) {
      if (participant != currentUserId) {
        return participant;
      }
    }
    return '';
  }

  String _getOtherUsername(DocumentSnapshot chatDoc) {
    List<dynamic> participants = List<dynamic>.from(
      chatDoc.get('participants'),
    );
    String currentUserId = Provider.of<AuthProvider>(
      context,
      listen: false,
    ).user!.uid;

    for (String participant in participants) {
      if (participant != currentUserId) {
        return chatDoc.get('participantNames')[participant] ?? participant;
      }
    }
    return '';
  }

  @override
  void initState() {
    super.initState();

    // If we have an initial chat ID, navigate directly to that chat
    if (widget.initialChatId != null && widget.initialChatId!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _navigateToChatScreen(
            widget.initialChatId!,
            widget.targetUserId ?? '',
            widget.targetUsername ?? '',
          );
        }
      });
    } else {
      _loadChats();
    }
  }

  @override
  void dispose() {
    _chatsStream = null;
    super.dispose();
  }

  @override
  void didUpdateWidget(ChatListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Refresh chats when returning to this screen
    if (widget.initialChatId?.isNotEmpty != true &&
        oldWidget.initialChatId != widget.initialChatId) {
      _loadChats();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh when dependencies change (like user state)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.initialChatId?.isEmpty != false) {
        _loadChats();
      }
    });
  }

  void _showDeleteChatDialog(String chatId, String otherUsername) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Chat'),
          content: Text(
            'Are you sure you want to delete the conversation with $otherUsername? '
            'This action cannot be undone and all messages will be permanently deleted.',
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
                if (mounted) {
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (context) => const AlertDialog(
                      content: Row(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(width: 16),
                          Text('Deleting chat...'),
                        ],
                      ),
                    ),
                  );
                }

                // Delete the chat
                final chatProvider = Provider.of<ChatProvider>(
                  context,
                  listen: false,
                );
                await chatProvider.deleteChat(chatId);

                // Close loading dialog
                if (mounted) {
                  Navigator.pop(context);
                }

                // Show result message
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        chatProvider.errorMessage != null
                            ? 'Failed to delete chat'
                            : 'Chat deleted successfully',
                      ),
                      backgroundColor: chatProvider.errorMessage != null
                          ? AppTheme.errorColor
                          : Colors.green,
                    ),
                  );
                }

                // Refresh chat list after successful deletion
                if (chatProvider.errorMessage == null) {
                  _loadChats();
                }
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  void _navigateToChatScreen(
    String chatId,
    String targetUserId,
    String targetUsername,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          chatId: chatId,
          otherUserId: targetUserId,
          otherUsername: targetUsername,
        ),
      ),
    ).then((_) {
      // Refresh chat list when returning from chat
      if (mounted) {
        _loadChats();
      }
    });
  }

  void _showStartNewChatDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        String searchUsername = '';
        return AlertDialog(
          title: const Text('Start New Conversation'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter the username of the person you want to chat with:',
              ),
              const SizedBox(height: 16),
              TextField(
                onChanged: (value) => searchUsername = value.trim(),
                decoration: const InputDecoration(
                  hintText: 'Enter username',
                  border: OutlineInputBorder(),
                ),
                autofocus: true,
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
                if (searchUsername.isNotEmpty) {
                  await _searchAndStartChat(searchUsername);
                }
              },
              child: const Text('Search'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _searchAndStartChat(String searchUsername) async {
    try {
      // Show loading indicator
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const AlertDialog(
            content: Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 16),
                Text('Searching...'),
              ],
            ),
          ),
        );
      }

      // Search for user by username
      QuerySnapshot userSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('username', isEqualTo: searchUsername.toLowerCase())
          .limit(1)
          .get();

      // Close loading dialog
      if (mounted) {
        Navigator.pop(context);
      }

      if (userSnapshot.docs.isNotEmpty) {
        String targetUserId = userSnapshot.docs.first.id;
        String targetUsername = userSnapshot.docs.first.get('username');

        // Create or get chat with this user
        final chatProvider = Provider.of<ChatProvider>(context, listen: false);
        String chatId = await chatProvider.createOrGetChat(targetUserId);

        if (chatId.isNotEmpty) {
          _navigateToChatScreen(chatId, targetUserId, targetUsername);
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Failed to create conversation'),
                backgroundColor: AppTheme.errorColor,
              ),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('User not found'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    } catch (e) {
      // Close loading dialog if open
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error searching for user: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _loadChats() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    if (authProvider.user == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      QuerySnapshot snapshot;

      if (authProvider.userModel?.isModerator == true) {
        // Moderators only see broadcasts they created
        snapshot = await FirebaseFirestore.instance
            .collection('chats')
            .where('participants', arrayContains: authProvider.user!.uid)
            .where('isModeratorBroadcast', isEqualTo: true)
            .where('createdBy', isEqualTo: authProvider.user!.uid)
            .get();
      } else {
        // Regular users see all chats except moderator broadcasts they didn't create
        snapshot = await FirebaseFirestore.instance
            .collection('chats')
            .where('participants', arrayContains: authProvider.user!.uid)
            .get();
      }

      if (mounted) {
        setState(() {
          _chats = snapshot.docs;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading chats: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _calculateUnreadCount() {
    int unreadCount = 0;
    for (DocumentSnapshot chatDoc in _chats) {
      Map<String, dynamic> chatData = chatDoc.data() as Map<String, dynamic>;
      // Simple logic - count chats with unread messages
      if (chatData['unreadByUserCount'] != null &&
          (chatData['unreadByUserCount'] as int) > 0) {
        unreadCount += chatData['unreadByUserCount'] as int;
      }
    }
    _unreadCount = unreadCount;
  }

  Future<void> _loadChatHistories() async {
    for (DocumentSnapshot chatDoc in _chats) {
      String chatId = chatDoc.id;
      try {
        // Load last 3 messages for each chat
        QuerySnapshot messageSnapshot = await FirebaseFirestore.instance
            .collection('chats')
            .doc(chatId)
            .collection('messages')
            .orderBy('createdAt', descending: true)
            .limit(3)
            .get();

        if (mounted) {
          setState(() {
            _chatHistories[chatId] = messageSnapshot.docs;
          });
        }
      } catch (e) {
        debugPrint('Error loading chat history for $chatId: $e');
      }
    }
  }

  Widget _buildChatHistory(String chatId) {
    List<DocumentSnapshot> messages = _chatHistories[chatId] ?? [];

    if (messages.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: messages.take(2).map((messageDoc) {
          Map<String, dynamic> messageData =
              messageDoc.data() as Map<String, dynamic>;
          String content = messageData['content']?.toString() ?? '';
          Timestamp? timestamp = messageData['createdAt'] as Timestamp?;

          // Truncate long messages
          if (content.length > 30) {
            content = '${content.substring(0, 30)}...';
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 2, left: 8),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[400],
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    content,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                      fontStyle: FontStyle.italic,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (timestamp != null)
                  Text(
                    _formatMessageTime(timestamp),
                    style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                  ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  String _formatMessageTime(Timestamp timestamp) {
    DateTime dateTime = timestamp.toDate();
    DateTime now = DateTime.now();

    if (dateTime.day == now.day) {
      return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else if (dateTime.year == now.year) {
      return '${dateTime.month}/${dateTime.day}';
    } else {
      return '${dateTime.month}/${dateTime.day}/${dateTime.year.toString().substring(2)}';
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
        title: Text(
          authProvider.userModel?.isModerator == true
              ? 'Broadcasts'
              : 'Messages',
          style: theme.appBarTheme.titleTextStyle,
        ),
        actions: [
          if (authProvider.userModel?.isModerator != true)
            IconButton(
              icon: const Icon(Icons.report),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ReportScreen()),
                );
              },
              tooltip: 'Contact Support',
            ),
        ],
      ),
      body: authProvider.user == null
          ? Center(
              child: Text(
                'Please sign in to view messages',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.textTheme.bodyMedium?.color?.withValues(
                    alpha: 0.7,
                  ),
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadChats,
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : _chats.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            authProvider.userModel?.isModerator == true
                                ? Icons.campaign_outlined
                                : Icons.chat_bubble_outline,
                            size: 64,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            authProvider.userModel?.isModerator == true
                                ? 'No broadcasts sent'
                                : 'No conversations yet',
                            style: AppTheme.bodyStyle.copyWith(
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            authProvider.userModel?.isModerator == true
                                ? 'Send broadcasts to all users'
                                : 'Start a conversation with other users',
                            style: AppTheme.captionStyle.copyWith(
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _chats.length,
                      itemBuilder: (context, index) {
                        DocumentSnapshot chatDoc = _chats[index];
                        Map<String, dynamic> chatData =
                            chatDoc.data() as Map<String, dynamic>;
                        List<String> participants = List<String>.from(
                          chatData['participants'] ?? [],
                        );
                        String otherUserId = participants.firstWhere(
                          (id) => id != authProvider.user?.uid,
                          orElse: () => '',
                        );

                        return Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: chatData['isModeratorBroadcast'] == true
                                ? CircleAvatar(
                                    backgroundColor: Colors.purple,
                                    child: const Icon(
                                      Icons.campaign,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  )
                                : CircleAvatar(
                                    backgroundImage:
                                        chatData['participantProfileImages']?[otherUserId] !=
                                            null
                                        ? NetworkImage(
                                            chatData['participantProfileImages'][otherUserId]
                                                .toString(),
                                          )
                                        : null,
                                    child:
                                        chatData['participantProfileImages']?[otherUserId] !=
                                            null
                                        ? null
                                        : const Icon(Icons.person),
                                  ),
                            title: Text(
                              chatData['isModeratorBroadcast'] == true
                                  ? 'Broadcast Message'
                                  : (chatData['participantNames']?[otherUserId]
                                            ?.toString() ??
                                        'Unknown'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  chatData['lastMessage']?.toString() ??
                                      'No messages yet',
                                  style: TextStyle(
                                    color: chatData['lastMessageAt'] != null
                                        ? Colors.grey
                                        : Colors.grey[600],
                                    fontSize: 14,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                _buildChatHistory(chatDoc.id),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (chatData['lastMessageAt'] != null)
                                  Text(
                                    _formatTimestamp(chatData['lastMessageAt']),
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 12,
                                    ),
                                  ),
                                const SizedBox(width: 8),
                                // Show moderator badge if it's a moderator broadcast
                                if (chatData['isModeratorBroadcast'] == true)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.purple,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Text(
                                      'MOD',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                const SizedBox(width: 8),
                                PopupMenuButton<String>(
                                  icon: const Icon(
                                    Icons.more_vert,
                                    color: Colors.grey,
                                  ),
                                  onSelected: (value) {
                                    if (value == 'delete') {
                                      _showDeleteChatDialog(
                                        chatDoc.id,
                                        _getOtherUsername(chatDoc),
                                      );
                                    }
                                  },
                                  itemBuilder: (BuildContext context) {
                                    return [
                                      const PopupMenuItem<String>(
                                        value: 'delete',
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.delete,
                                              color: Colors.red,
                                            ),
                                            SizedBox(width: 8),
                                            Text('Delete chat'),
                                          ],
                                        ),
                                      ),
                                    ];
                                  },
                                ),
                              ],
                            ),
                            onTap: () {
                              _navigateToChatScreen(
                                chatDoc.id,
                                otherUserId,
                                _getOtherUsername(chatDoc),
                              );
                            },
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton:
          authProvider.user != null &&
              authProvider.userModel?.isModerator != true
          ? FloatingActionButton(
              onPressed: () => _showStartNewChatDialog(),
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              child: const Icon(Icons.add),
              tooltip: 'Start new conversation',
            )
          : null,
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

  Future<void> _createTestChat() async {
    try {
      debugPrint('=== CREATING TEST CHAT ===');
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      if (authProvider.user == null) {
        debugPrint('No authenticated user');
        return;
      }

      // Try to create a chat with ourselves (for testing)
      final chatProvider = Provider.of<ChatProvider>(context, listen: false);
      String chatId = await chatProvider.createOrGetChat(
        authProvider.user!.uid,
      );

      debugPrint('Test chat created with ID: $chatId');

      // Send a test message
      await chatProvider.sendMessage(
        chatId,
        'Test message - ${DateTime.now()}',
        'text',
      );

      debugPrint('Test message sent');

      // Refresh the chat list
      await _loadChats();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Test chat created successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error creating test chat: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating test chat: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
