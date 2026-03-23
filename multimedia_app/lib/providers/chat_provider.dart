import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/constants.dart';
import '../models/message_model.dart';

class ChatProvider with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  List<MessageModel> _messages = [];
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<QuerySnapshot>? _messagesStreamSubscription;

  List<MessageModel> get messages => _messages;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<String> createOrGetChat(String otherUserId) async {
    if (_auth.currentUser == null) return '';

    try {
      String currentUserId = _auth.currentUser!.uid;
      List<String> participants = [currentUserId, otherUserId];
      participants.sort();

      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection(AppConstants.chatsCollection)
          .where('participants', isEqualTo: participants)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        // Check if participant names need updating
        DocumentSnapshot chatDoc = snapshot.docs.first;
        Map<String, dynamic> chatData = chatDoc.data() as Map<String, dynamic>;
        Map<String, dynamic>? participantNames =
            chatData['participantNames'] as Map<String, dynamic>?;

        bool needsUpdate = false;
        Map<String, String> updatedNames = {};

        // Get current user data
        DocumentSnapshot currentUserDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUserId)
            .get();

        DocumentSnapshot otherUserDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(otherUserId)
            .get();

        // Check and update current user name
        if (currentUserDoc.exists) {
          Map<String, dynamic> userData =
              currentUserDoc.data() as Map<String, dynamic>;
          String currentUsername = userData['username']?.toString() ?? '';
          if (currentUsername.isNotEmpty &&
              (participantNames?[currentUserId] != currentUsername ||
                  participantNames?[currentUserId] == 'Unknown')) {
            updatedNames[currentUserId] = currentUsername;
            needsUpdate = true;
          }
        }

        // Check and update other user name
        if (otherUserDoc.exists) {
          Map<String, dynamic> userData =
              otherUserDoc.data() as Map<String, dynamic>;
          String otherUsername = userData['username']?.toString() ?? '';
          if (otherUsername.isNotEmpty &&
              (participantNames?[otherUserId] != otherUsername ||
                  participantNames?[otherUserId] == 'Unknown')) {
            updatedNames[otherUserId] = otherUsername;
            needsUpdate = true;
          }
        }

        // Update chat if names need fixing
        if (needsUpdate && updatedNames.isNotEmpty) {
          await FirebaseFirestore.instance
              .collection(AppConstants.chatsCollection)
              .doc(chatDoc.id)
              .update({'participantNames': updatedNames});
          debugPrint('Updated chat participant names: $updatedNames');
        }

        return chatDoc.id;
      }

      // Get user data for both participants
      DocumentSnapshot currentUserDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .get();

      DocumentSnapshot otherUserDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(otherUserId)
          .get();

      Map<String, String> participantNames = {};
      Map<String, String> participantProfileImages = {};

      if (currentUserDoc.exists) {
        Map<String, dynamic> userData =
            currentUserDoc.data() as Map<String, dynamic>;
        String currentUsername = userData['username']?.toString() ?? '';
        participantNames[currentUserId] = currentUsername.isNotEmpty
            ? currentUsername
            : currentUserId;
        participantProfileImages[currentUserId] =
            userData['profileImageUrl']?.toString() ?? '';
        debugPrint('Current user username: $currentUsername');
      } else {
        participantNames[currentUserId] = currentUserId;
        debugPrint('Current user doc not found, using UID: $currentUserId');
      }

      if (otherUserDoc.exists) {
        Map<String, dynamic> userData =
            otherUserDoc.data() as Map<String, dynamic>;
        String otherUsername = userData['username']?.toString() ?? '';
        participantNames[otherUserId] = otherUsername.isNotEmpty
            ? otherUsername
            : otherUserId;
        participantProfileImages[otherUserId] =
            userData['profileImageUrl']?.toString() ?? '';
        debugPrint('Other user username: $otherUsername');
      } else {
        participantNames[otherUserId] = otherUserId;
        debugPrint('Other user doc not found, using UID: $otherUserId');
      }

      DocumentReference chatRef = await FirebaseFirestore.instance
          .collection(AppConstants.chatsCollection)
          .add({
            'participants': participants,
            'participantNames': participantNames,
            'participantProfileImages': participantProfileImages,
            'lastMessage': '',
            'lastMessageAt': Timestamp.now(),
            'unreadByUserCount': 0,
            'unreadByAdminCount': 0,
          });

      return chatRef.id;
    } catch (e) {
      _errorMessage = 'Error creating chat';
      return '';
    }
  }

  void streamMessages(String chatId) {
    if (chatId.isEmpty) return;

    debugPrint('Setting up message stream for chat: $chatId');

    // Set loading state initially
    _setLoading(true);

    // Cancel existing subscription if any
    _messagesStreamSubscription?.cancel();

    // Clear existing messages for this chat
    _messages.clear();

    // Add timeout to prevent infinite loading
    Timer? loadingTimeout = Timer(const Duration(seconds: 10), () {
      if (_isLoading) {
        _setLoading(false);
        debugPrint('Message stream loading timeout');
      }
    });

    _messagesStreamSubscription = FirebaseFirestore.instance
        .collection(AppConstants.chatsCollection)
        .doc(chatId)
        .collection(AppConstants.messagesCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
          (snapshot) {
            loadingTimeout.cancel(); // Cancel timeout when data arrives
            debugPrint(
              'Stream received ${snapshot.docs.length} messages for chat $chatId',
            );

            try {
              _messages = snapshot.docs
                  .map((doc) {
                    // Add chatId to message data if it doesn't exist
                    Map<String, dynamic> data = doc.data();
                    data['chatId'] = chatId; // Ensure chatId is set
                    return MessageModel.fromFirestore(doc, data);
                  })
                  .where(
                    (message) => message.content.isNotEmpty,
                  ) // Filter out empty messages
                  .toList();

              _setLoading(false);
              notifyListeners();
            } catch (e) {
              debugPrint('Error processing messages: $e');
              _setLoading(false);
              notifyListeners();
            }
          },
          onError: (error) {
            loadingTimeout.cancel(); // Cancel timeout on error
            debugPrint('Error in message stream: $error');
            _setLoading(false); // Set loading to false on error too
            notifyListeners();
          },
        );
  }

  Future<bool> canSendMessage(String otherUserId) async {
    if (_auth.currentUser == null) return false;

    String currentUserId = _auth.currentUser!.uid;

    // Check if either user is a moderator
    bool isCurrentUserModerator = await _checkIfModerator(currentUserId);
    bool isOtherUserModerator = await _checkIfModerator(otherUserId);

    // Moderators can message anyone
    if (isCurrentUserModerator) {
      return true;
    }

    // Regular users cannot message moderators at all
    if (isOtherUserModerator) {
      return false;
    }

    // Regular users can message other regular users
    return true;
  }

  Future<bool> canReplyToMessage(String chatId) async {
    if (_auth.currentUser == null) return false;

    String currentUserId = _auth.currentUser!.uid;
    bool isCurrentUserModerator = await _checkIfModerator(currentUserId);

    // Get chat participants to check if other user is moderator
    try {
      DocumentSnapshot chatDoc = await FirebaseFirestore.instance
          .collection(AppConstants.chatsCollection)
          .doc(chatId)
          .get();

      if (chatDoc.exists) {
        Map<String, dynamic> chatData = chatDoc.data() as Map<String, dynamic>;
        List<String> participants = List<String>.from(
          chatData['participants'] ?? [],
        );

        for (String participant in participants) {
          if (participant != currentUserId) {
            bool isOtherUserModerator = await _checkIfModerator(participant);
            // Regular users cannot reply to moderators
            if (!isCurrentUserModerator && isOtherUserModerator) {
              return false;
            }
          }
        }
      }
    } catch (e) {
      // Error checking, default to false for safety
      return false;
    }

    return true;
  }

  Future<void> sendMessage(
    String chatId,
    String content,
    String messageType,
  ) async {
    if (_auth.currentUser == null || chatId.isEmpty) return;

    // debugPrint('=== sendMessage called ===');
    // debugPrint('chatId: $chatId');
    // debugPrint('content: $content');
    // debugPrint('messageType: $messageType');
    // debugPrint('currentUser: ${_auth.currentUser!.uid}');

    _setLoading(true);
    _errorMessage = null;

    try {
      // First verify the user is a participant in the chat
      // debugPrint('Checking chat document...');
      DocumentSnapshot chatDoc = await FirebaseFirestore.instance
          .collection(AppConstants.chatsCollection)
          .doc(chatId)
          .get();

      if (!chatDoc.exists) {
        // debugPrint('ERROR: Chat does not exist');
        throw Exception('Chat does not exist');
      }

      // debugPrint('Chat document exists, checking participants...');
      Map chatData = chatDoc.data() as Map<String, dynamic>;
      List<dynamic> participants = List<dynamic>.from(
        chatData['participants'] ?? [],
      );
      // debugPrint('Chat participants: $participants');
      // debugPrint(
      //   'Current user in participants: ${participants.contains(_auth.currentUser!.uid)}',
      // );

      if (!participants.contains(_auth.currentUser!.uid)) {
        // debugPrint('ERROR: User is not a participant in this chat');
        throw Exception('User is not a participant in this chat');
      }

      // Create message with all required fields
      MessageModel message = MessageModel(
        id: '',
        chatId: chatId,
        senderId: _auth.currentUser!.uid,
        content: content,
        messageType: messageType,
        createdAt: Timestamp.now(),
        isAutomated: false,
      );

      // Add message to database
      await FirebaseFirestore.instance
          .collection(AppConstants.chatsCollection)
          .doc(chatId)
          .collection(AppConstants.messagesCollection)
          .add(message.toMap());

      // Update chat with last message info
      await FirebaseFirestore.instance
          .collection(AppConstants.chatsCollection)
          .doc(chatId)
          .update({
            'lastMessage': messageType == AppConstants.textType
                ? content
                : 'Media message',
            'lastMessageAt': Timestamp.now(),
          });
    } catch (e) {
      // debugPrint('Error in sendMessage: $e');
      _errorMessage = 'Error sending message: ${e.toString()}';
    }

    _setLoading(false);
  }

  Future<void> sendImageMessage(String chatId, String imageUrl) async {
    await sendMessage(chatId, imageUrl, AppConstants.imageType);
  }

  Future<void> deleteChat(String chatId) async {
    if (_auth.currentUser == null || chatId.isEmpty) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      // First verify the user is a participant in the chat
      DocumentSnapshot chatDoc = await FirebaseFirestore.instance
          .collection(AppConstants.chatsCollection)
          .doc(chatId)
          .get();

      if (!chatDoc.exists) {
        throw Exception('Chat does not exist');
      }

      Map chatData = chatDoc.data() as Map<String, dynamic>;
      List<dynamic> participants = List<dynamic>.from(
        chatData['participants'] ?? [],
      );

      bool isModeratorBroadcast = chatData['isModeratorBroadcast'] == true;
      String currentUserId = _auth.currentUser!.uid;

      // For moderator broadcasts, check if current user is the creator
      if (isModeratorBroadcast) {
        String createdBy = chatData['createdBy'] ?? '';
        if (currentUserId != createdBy) {
          throw Exception(
            'Only the broadcast creator can delete this broadcast',
          );
        }
      } else {
        // For regular chats, check if user is a participant
        if (!participants.contains(currentUserId)) {
          throw Exception('User is not a participant in this chat');
        }
      }

      // Delete all messages in the chat
      QuerySnapshot messagesSnapshot = await FirebaseFirestore.instance
          .collection(AppConstants.chatsCollection)
          .doc(chatId)
          .collection(AppConstants.messagesCollection)
          .get();

      for (DocumentSnapshot messageDoc in messagesSnapshot.docs) {
        await messageDoc.reference.delete();
      }

      // Delete the chat document itself
      await FirebaseFirestore.instance
          .collection(AppConstants.chatsCollection)
          .doc(chatId)
          .delete();

      // Clear messages from local state if this is the current chat
      if (_messages.isNotEmpty && _messages.first.chatId == chatId) {
        clearMessages(chatId: chatId);
      }
    } catch (e) {
      debugPrint('Error deleting chat: $e');
      _errorMessage = 'Error deleting chat: ${e.toString()}';
    }

    _setLoading(false);
  }

  Future<void> deleteMessage(String chatId, String messageId) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      await FirebaseFirestore.instance
          .collection(AppConstants.chatsCollection)
          .doc(chatId)
          .collection(AppConstants.messagesCollection)
          .doc(messageId)
          .delete();
    } catch (e) {
      _errorMessage = 'Error deleting message';
    }

    _setLoading(false);
  }

  Future<List<DocumentSnapshot>> getChatList() async {
    if (_auth.currentUser == null) return [];

    try {
      debugPrint('=== CHAT PROVIDER GET CHAT LIST ===');
      debugPrint('Current User ID: ${_auth.currentUser!.uid}');

      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection(AppConstants.chatsCollection)
          .where('participants', arrayContains: _auth.currentUser!.uid)
          .orderBy('lastMessageAt', descending: true)
          .get();

      debugPrint('Query completed successfully');
      debugPrint('Chat list count: ${snapshot.docs.length}');

      for (var doc in snapshot.docs) {
        debugPrint('Chat Doc ID: ${doc.id}');
        debugPrint('Chat Doc Data: ${doc.data()}');
      }

      return snapshot.docs;
    } catch (e) {
      debugPrint('=== CHAT PROVIDER ERROR ===');
      debugPrint('Error in getChatList: $e');
      debugPrint('Error type: ${e.runtimeType}');
      _errorMessage = 'Error fetching chat list';
      return [];
    }
  }

  List<MessageModel> getMessagesForChat(String chatId) {
    return _messages.where((message) => message.chatId == chatId).toList();
  }

  void clearMessages({String? chatId}) {
    if (chatId != null) {
      // Only clear messages for the specific chat
      _messages.removeWhere((message) => message.chatId == chatId);
    } else {
      // Clear all messages (original behavior)
      _messages.clear();
    }
    _messagesStreamSubscription?.cancel();
    _messagesStreamSubscription = null;
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  Future<void> markMessagesAsRead(String chatId) async {
    if (_auth.currentUser == null || chatId.isEmpty) return;

    try {
      DocumentSnapshot chatDoc = await FirebaseFirestore.instance
          .collection(AppConstants.chatsCollection)
          .doc(chatId)
          .get();

      if (chatDoc.exists) {
        // Reset unread count for current user
        await FirebaseFirestore.instance
            .collection(AppConstants.chatsCollection)
            .doc(chatId)
            .update({'unreadByUserCount': 0, 'unreadByAdminCount': 0});
      }
    } catch (e) {
      _errorMessage = 'Error marking messages as read';
    }
  }

  Future<int> getUnreadCount(String chatId) async {
    if (_auth.currentUser == null || chatId.isEmpty) return 0;

    try {
      DocumentSnapshot chatDoc = await FirebaseFirestore.instance
          .collection(AppConstants.chatsCollection)
          .doc(chatId)
          .get();

      if (chatDoc.exists) {
        Map<String, dynamic> chatData = chatDoc.data() as Map<String, dynamic>;
        String currentUserId = _auth.currentUser!.uid;

        // Check if current user is admin (simplified logic)
        bool isAdmin = await _checkIfAdmin(currentUserId);

        return isAdmin
            ? (chatData['unreadByAdminCount'] ?? 0) as int
            : (chatData['unreadByUserCount'] ?? 0) as int;
      }
    } catch (e) {
      _errorMessage = 'Error getting unread count';
    }

    return 0;
  }

  Future<bool> _checkIfModerator(String userId) async {
    try {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (userDoc.exists) {
        Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
        return userData['isModerator'] == true;
      }
    } catch (e) {
      // Error checking moderator status, default to false
    }
    return false;
  }

  Future<bool> _checkIfAdmin(String userId) async {
    try {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (userDoc.exists) {
        Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
        return userData['role'] == 'admin' || userData['isAdmin'] == true;
      }
    } catch (e) {
      // Error checking admin status, default to false
    }
    return false;
  }

  Future<void> sendReport(String content, String reportType) async {
    if (_auth.currentUser == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      DocumentReference reportRef = await FirebaseFirestore.instance
          .collection('reports')
          .add({
            'senderId': _auth.currentUser!.uid,
            'content': content,
            'reportType': reportType,
            'status': 'pending',
            'createdAt': Timestamp.now(),
            'isResolved': false,
          });

      // Send notification to all moderators
      await _sendModeratorNotification(reportRef.id, reportType, content);
    } catch (e) {
      _errorMessage = 'Error sending report';
    }

    _setLoading(false);
  }

  Future<void> _sendModeratorNotification(
    String reportId,
    String reportType,
    String content,
  ) async {
    try {
      // Get all moderators
      QuerySnapshot moderatorsSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('isModerator', isEqualTo: true)
          .get();

      for (DocumentSnapshot moderatorDoc in moderatorsSnapshot.docs) {
        await FirebaseFirestore.instance.collection('notifications').add({
          'userId': moderatorDoc.id,
          'senderId': _auth.currentUser!.uid,
          'type': 'bug_report',
          'title': 'New Bug Report Submitted',
          'message':
              'A new ${reportType.replaceAll('_', ' ')} has been submitted',
          'data': {
            'reportId': reportId,
            'reportType': reportType,
            'preview': content.length > 50
                ? content.substring(0, 50) + '...'
                : content,
          },
          'isRead': false,
          'createdAt': Timestamp.now(),
        });
      }
    } catch (e) {
      // Don't set error message here as the report was already sent successfully
      print('Error sending moderator notification: $e');
    }
  }

  Future<void> sendAutomatedModeratorMessage(
    String userId,
    String content,
    String messageType,
  ) async {
    if (_auth.currentUser == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      // Create or get chat with user
      String chatId = await createOrGetChat(userId);
      if (chatId.isEmpty) return;

      // Create automated message
      Map<String, dynamic> messageData = {
        'chatId': chatId,
        'senderId': _auth.currentUser!.uid,
        'content': content,
        'messageType': messageType,
        'createdAt': Timestamp.now(),
        'isAutomated': true,
      };

      // Add the message
      await FirebaseFirestore.instance
          .collection(AppConstants.chatsCollection)
          .doc(chatId)
          .collection(AppConstants.messagesCollection)
          .add(messageData);

      // Update chat document to mark as moderator broadcast
      await FirebaseFirestore.instance
          .collection(AppConstants.chatsCollection)
          .doc(chatId)
          .update({
            'lastMessage': content,
            'lastMessageAt': Timestamp.now(),
            'isModeratorBroadcast': messageType == 'broadcast',
            'lastMessageType': messageType,
          });

      debugPrint('Moderator message sent to user $userId in chat $chatId');
    } catch (e) {
      debugPrint('Error sending automated moderator message: $e');
      _errorMessage = 'Error sending message';
    }

    _setLoading(false);
  }

  Future<void> broadcastToAllUsers(String content, String messageType) async {
    if (_auth.currentUser == null) return;

    _setLoading(true);
    _errorMessage = null;

    try {
      // Get all regular users
      QuerySnapshot usersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('isModerator', isEqualTo: false)
          .get();

      for (DocumentSnapshot userDoc in usersSnapshot.docs) {
        await sendAutomatedModeratorMessage(userDoc.id, content, messageType);
      }
    } catch (e) {
      _errorMessage = 'Error broadcasting message';
    }

    _setLoading(false);
  }

  Future<List<DocumentSnapshot>> getModeratorList() async {
    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('isModerator', isEqualTo: true)
          .get();

      return snapshot.docs;
    } catch (e) {
      _errorMessage = 'Error fetching moderator list';
      return [];
    }
  }

  Future<String> createOrGetModeratorChat() async {
    if (_auth.currentUser == null) return '';

    List<DocumentSnapshot> moderators = await getModeratorList();
    if (moderators.isEmpty) return '';

    // For now, create chat with the first available moderator
    // In a real app, you might want to implement load balancing
    String moderatorId = moderators.first.id;
    return await createOrGetChat(moderatorId);
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _messagesStreamSubscription?.cancel();
    super.dispose();
  }
}
