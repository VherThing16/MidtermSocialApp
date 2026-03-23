import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/theme.dart';

class ModeratorBroadcastScreen extends StatefulWidget {
  const ModeratorBroadcastScreen({super.key});

  @override
  State<ModeratorBroadcastScreen> createState() => _ModeratorBroadcastScreenState();
}

class _ModeratorBroadcastScreenState extends State<ModeratorBroadcastScreen> {
  final _messageController = TextEditingController();
  final _targetUserController = TextEditingController();
  String _broadcastType = 'all';
  bool _isSending = false;

  final List<String> _broadcastTypes = [
    'all',
    'specific_user',
  ];

  @override
  void dispose() {
    _messageController.dispose();
    _targetUserController.dispose();
    super.dispose();
  }

  Future<void> _sendBroadcast() async {
    if (_messageController.text.trim().isEmpty) {
      _showError('Please enter a message');
      return;
    }

    if (_broadcastType == 'specific_user' && _targetUserController.text.trim().isEmpty) {
      _showError('Please enter a target user ID');
      return;
    }

    setState(() {
      _isSending = true;
    });

    final chatProvider = Provider.of<ChatProvider>(context, listen: false);

    try {
      if (_broadcastType == 'all') {
        await chatProvider.broadcastToAllUsers(
          _messageController.text.trim(),
          'text',
        );
      } else {
        // For specific user, we'd need to implement user lookup
        // For now, we'll show a placeholder
        _showError('Specific user messaging not yet implemented');
        setState(() {
          _isSending = false;
        });
        return;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Message broadcasted successfully'),
            backgroundColor: Colors.green,
          ),
        );
        _messageController.clear();
        _targetUserController.clear();
      }
    } catch (e) {
      _showError('Failed to send broadcast: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authProvider = Provider.of<AuthProvider>(context);

    // Only allow moderators to access this screen
    if (authProvider.userModel?.isModerator != true) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.appBarTheme.backgroundColor,
          elevation: 0,
          title: Text(
            'Access Denied',
            style: theme.appBarTheme.titleTextStyle,
          ),
        ),
        body: const Center(
          child: Text('You do not have permission to access this screen.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: Text(
          'Moderator Broadcast',
          style: theme.appBarTheme.titleTextStyle,
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Broadcast Type',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _broadcastType,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor: AppTheme.surfaceColor,
              ),
              items: _broadcastTypes.map((type) {
                return DropdownMenuItem<String>(
                  value: type,
                  child: Text(
                    type == 'all' ? 'All Users' : 'Specific User',
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _broadcastType = value;
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            if (_broadcastType == 'specific_user') ...[
              Text(
                'Target User ID',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _targetUserController,
                decoration: InputDecoration(
                  hintText: 'Enter user ID...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  filled: true,
                  fillColor: AppTheme.surfaceColor,
                ),
              ),
              const SizedBox(height: 16),
            ],
            Text(
              'Message',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _messageController,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: 'Enter your message to broadcast...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                filled: true,
                fillColor: AppTheme.surfaceColor,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSending ? null : _sendBroadcast,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isSending
                    ? const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      )
                    : const Text('Send Broadcast'),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                border: Border.all(color: Colors.blue),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.blue, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Important Notice',
                        style: TextStyle(
                          color: Colors.blue[800],
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Users cannot reply to moderator messages\n'
                    '• These are one-way automated communications\n'
                    '• Messages will be delivered as system notifications',
                    style: TextStyle(
                      color: Colors.blue[700],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
