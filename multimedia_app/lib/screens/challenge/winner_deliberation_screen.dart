import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/challenge_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/post_provider.dart';
import '../../models/challenge_model.dart';
import '../../models/challenge_submission_model.dart';
import '../../models/post_model.dart';
import '../../core/theme.dart';

class WinnerDeliberationScreen extends StatefulWidget {
  final ChallengeModel challenge;

  const WinnerDeliberationScreen({super.key, required this.challenge});

  @override
  State<WinnerDeliberationScreen> createState() => _WinnerDeliberationScreenState();
}

class _WinnerDeliberationScreenState extends State<WinnerDeliberationScreen> {
  List<ChallengeSubmissionModel> _submissions = [];
  Map<String, PostModel> _submissionPosts = {};
  bool _isLoading = false;
  String? _selectedSubmissionId;
  final TextEditingController _announcementController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSubmissions();
  }

  @override
  void dispose() {
    _announcementController.dispose();
    super.dispose();
  }

  Future<void> _loadSubmissions() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Get all submissions for this challenge
      QuerySnapshot submissionSnapshot = await FirebaseFirestore.instance
          .collection('challengeSubmissions')
          .where('challengeId', isEqualTo: widget.challenge.id)
          .orderBy('submittedAt', descending: true)
          .get();

      List<ChallengeSubmissionModel> submissions = submissionSnapshot.docs
          .map((doc) => ChallengeSubmissionModel.fromFirestore(doc))
          .toList();

      // Load the posts for each submission
      Map<String, PostModel> posts = {};
      for (var submission in submissions) {
        DocumentSnapshot postDoc = await FirebaseFirestore.instance
            .collection('posts')
            .doc(submission.postId)
            .get();
        
        if (postDoc.exists) {
          posts[submission.id] = PostModel.fromFirestore(postDoc);
        }
      }

      if (mounted) {
        setState(() {
          _submissions = submissions;
          _submissionPosts = posts;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading submissions: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _selectWinner(String submissionId) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    if (authProvider.userModel?.isModerator != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Only moderators can select winners'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    setState(() {
      _selectedSubmissionId = submissionId;
    });
  }

  Future<void> _announceWinner() async {
    if (_selectedSubmissionId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a winner first'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    if (_announcementController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please write an announcement message'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    ChallengeSubmissionModel? selectedSubmission;
    for (var submission in _submissions) {
      if (submission.id == _selectedSubmissionId) {
        selectedSubmission = submission;
        break;
      }
    }

    if (selectedSubmission == null) return;

    try {
      final challengeProvider = Provider.of<ChallengeProvider>(context, listen: false);
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // Update challenge with winner info
      await challengeProvider.updateChallengeWinner(
        widget.challenge.id,
        selectedSubmission.userId,
        selectedSubmission.username,
        authProvider.user!.uid,
      );

      // Create announcement post
      await _createAnnouncementPost(selectedSubmission);

      // Award points to winner
      await _awardPointsToWinner(selectedSubmission.userId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Winner announced successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error announcing winner: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _createAnnouncementPost(ChallengeSubmissionModel winner) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    Map<String, dynamic> announcementData = {
      'userId': authProvider.user!.uid,
      'caption': _announcementController.text.trim(),
      'mediaUrl': widget.challenge.imageUrl,
      'mediaType': 'image',
      'likeCount': 0,
      'saveCount': 0,
      'commentCount': 0,
      'challengeId': widget.challenge.id,
      'tags': ['winner', 'announcement', widget.challenge.type],
      'createdAt': Timestamp.now(),
      'isAnnouncement': true,
      'isSuspended': false,
      'isDeleted': false,
    };

    DocumentReference postRef = await FirebaseFirestore.instance
        .collection('posts')
        .add(announcementData);

    // Update challenge with announcement post ID
    await FirebaseFirestore.instance
        .collection('challenges')
        .doc(widget.challenge.id)
        .update({'announcementPostId': postRef.id});
  }

  Future<void> _awardPointsToWinner(String winnerId) async {
    // Get winner's current points
    DocumentSnapshot userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(winnerId)
        .get();

    if (userDoc.exists) {
      Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;
      int currentPoints = userData['points'] ?? 0;
      
      // Add challenge reward points
      await FirebaseFirestore.instance
          .collection('users')
          .doc(winnerId)
          .update({'points': currentPoints + widget.challenge.rewardPoints});
    }
  }

  Widget _buildSubmissionCard(ChallengeSubmissionModel submission) {
    PostModel? post = _submissionPosts[submission.id];
    bool isSelected = _selectedSubmissionId == submission.id;

    if (post == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Post not found'),
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.all(8),
      elevation: isSelected ? 8 : 2,
      color: isSelected ? Colors.orange.withValues(alpha: 0.1) : null,
      child: InkWell(
        onTap: () => _selectWinner(submission.id),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundImage: NetworkImage(
                      'https://api.dicebear.com/7.x/avataaars/svg?seed=${submission.userId}',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          submission.username,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Submitted: ${submission.submittedAt.toDate().toString().substring(0, 16)}',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isSelected)
                    const Icon(
                      Icons.check_circle,
                      color: Colors.orange,
                      size: 24,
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
                    height: 150,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: 150,
                        color: Colors.grey[300],
                        child: const Icon(Icons.error),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    if (authProvider.userModel?.isModerator != true) {
      return Scaffold(
        appBar: AppBar(
          title: Text('Winner Deliberation - ${widget.challenge.title}'),
        ),
        body: const Center(
          child: Text('Access denied. Moderator privileges required.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Winner Deliberation - ${widget.challenge.title}'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Challenge info
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: AppTheme.primaryColor.withValues(alpha: 0.1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Challenge: ${widget.challenge.title}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text('Reward: ${widget.challenge.rewardPoints} points'),
                Text('Type: ${widget.challenge.type.toUpperCase()}'),
                Text(
                  'Submissions: ${_submissions.length}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                if (widget.challenge.isInDeliberation)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'DELIBERATION PHASE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          
          // Submissions list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _submissions.isEmpty
                    ? const Center(
                        child: Text('No submissions found for this challenge'),
                      )
                    : ListView.builder(
                        itemCount: _submissions.length,
                        itemBuilder: (context, index) {
                          return _buildSubmissionCard(_submissions[index]);
                        },
                      ),
          ),

          // Winner selection and announcement
          if (_submissions.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Announcement Message',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _announcementController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'Write your winner announcement here...',
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _announceWinner,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _selectedSubmissionId != null
                            ? AppTheme.primaryColor
                            : Colors.grey,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(
                        _selectedSubmissionId != null
                            ? 'Announce Winner'
                            : 'Select a Winner First',
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
