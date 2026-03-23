import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/theme.dart';
import '../../widgets/message_bubble.dart';
import '../profile/user_profile_screen.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  final String otherUserId;
  final String otherUsername;

  const ChatScreen({
    super.key,
    required this.chatId,
    required this.otherUserId,
    required this.otherUsername,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _canSendMessage = true;

  @override
  void initState() {
    super.initState();
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);
    chatProvider.streamMessages(widget.chatId);
    _checkMessagingPermissions();
  }

  Future<void> _checkMessagingPermissions() async {
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);
    bool canReply = await chatProvider.canReplyToMessage(widget.chatId);
    if (mounted) {
      setState(() {
        _canSendMessage = canReply;
      });
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    // Don't clear messages here as it causes messages to disappear
    // Messages will be cleared when a new chat is opened
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.minScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty || !_canSendMessage) return;

    if (!_canSendMessage) {
      _showError(
        'You cannot reply to moderator messages. This is a one-way communication channel.',
      );
      return;
    }

    final chatProvider = Provider.of<ChatProvider>(context, listen: false);

    try {
      await chatProvider.sendMessage(
        widget.chatId,
        _messageController.text.trim(),
        'text',
      );

      _messageController.clear();
      _scrollToBottom();
    } catch (e) {
      _showError('Error sending message: $e');
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppTheme.errorColor),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chatProvider = Provider.of<ChatProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: GestureDetector(
          onTap: () {
            // Navigate to user profile when username is tapped
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => UserProfileScreen(
                  userId: widget.otherUserId,
                  username: widget.otherUsername,
                ),
              ),
            );
          },
          child: Text(
            widget.otherUsername,
            style: theme.appBarTheme.titleTextStyle?.copyWith(
              color: Colors.blue,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: chatProvider.getMessagesForChat(widget.chatId).isEmpty
                ? Center(
                    child: Text(
                      'Start a conversation',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.textTheme.bodyMedium?.color?.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    reverse: true,
                    padding: const EdgeInsets.all(16),
                    itemCount: chatProvider
                        .getMessagesForChat(widget.chatId)
                        .length,
                    itemBuilder: (context, index) {
                      final message = chatProvider.getMessagesForChat(
                        widget.chatId,
                      )[index];
                      final isMe = message.senderId == authProvider.user?.uid;

                      return MessageBubble(message: message, isMe: isMe);
                    },
                  ),
          ),
          if (chatProvider.isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        border: Border(top: BorderSide(color: Colors.grey[800]!)),
      ),
      child: Column(
        children: [
          if (!_canSendMessage)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                border: Border.all(color: Colors.orange),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: Colors.orange,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'You cannot reply to moderator messages. This is a one-way communication channel.',
                      style: TextStyle(color: Colors.orange[800], fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _messageController,
                  enabled: _canSendMessage,
                  decoration: InputDecoration(
                    hintText: _canSendMessage
                        ? 'Type a message...'
                        : 'Messaging disabled',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: _canSendMessage
                        ? AppTheme.backgroundColor
                        : Colors.grey.withValues(alpha: 0.1),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    suffixIcon: _canSendMessage
                        ? IconButton(
                            icon: const Icon(Icons.send),
                            onPressed: _sendMessage,
                            color: AppTheme.primaryColor,
                          )
                        : null,
                  ),
                  style: AppTheme.bodyStyle,
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
