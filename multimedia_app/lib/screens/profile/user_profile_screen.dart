import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:typed_data';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../models/user_model.dart';
import '../../models/post_model.dart';
import '../../core/theme.dart';
import '../../services/follow_service.dart';
import '../../services/local_image_service.dart';
import '../chat/chat_list_screen.dart';
import '../../widgets/post_card.dart';
import '../home/post_detail_screen.dart';

class UserProfileScreen extends StatefulWidget {
  final String userId;
  final String username;

  const UserProfileScreen({
    super.key,
    required this.userId,
    required this.username,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final FollowService _followService = FollowService();
  bool _isFollowLoading = false;
  bool _isFollowing = false;

  @override
  void initState() {
    super.initState();
    _checkFollowStatus();
  }

  Future<void> _checkFollowStatus() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null) return;

    try {
      bool isFollowing = await _followService.isFollowing(
        authProvider.user!.uid,
        widget.userId,
      );

      if (mounted) {
        setState(() {
          _isFollowing = isFollowing;
        });
      }
    } catch (e) {
      debugPrint('Error checking follow status: $e');
      // Keep current state if there's an error
    }
  }

  void _showFollowersModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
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
                      'Followers',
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
            // Followers List
            Expanded(
              child: FutureBuilder<List<UserModel>>(
                future: _followService.getFollowers(widget.userId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(child: Text('No followers yet'));
                  }

                  List<UserModel> followers = snapshot.data!;
                  return ListView.builder(
                    itemCount: followers.length,
                    itemBuilder: (context, index) {
                      UserModel follower = followers[index];
                      return ListTile(
                        leading: FutureBuilder<Uint8List?>(
                          future: LocalImageService.getProfileImageForUser(
                            follower.uid,
                          ),
                          builder: (context, snapshot) {
                            // Check local storage first
                            if (snapshot.hasData && snapshot.data != null) {
                              return CircleAvatar(
                                backgroundImage: MemoryImage(snapshot.data!),
                                child: null,
                              );
                            }

                            // Fallback to Firestore URL
                            return CircleAvatar(
                              backgroundImage:
                                  follower.profileImageUrl.isNotEmpty
                                  ? NetworkImage(follower.profileImageUrl)
                                  : null,
                              child: follower.profileImageUrl.isEmpty
                                  ? const Icon(Icons.person)
                                  : null,
                            );
                          },
                        ),
                        title: Text(follower.username),
                        subtitle: follower.bio.isNotEmpty
                            ? Text(
                                follower.bio,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              )
                            : null,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => UserProfileScreen(
                                userId: follower.uid,
                                username: follower.username,
                              ),
                            ),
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

  void _showFollowingModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.8,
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
                      'Following',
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
            // Following List
            Expanded(
              child: FutureBuilder<List<UserModel>>(
                future: _followService.getFollowing(widget.userId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(child: Text('Not following anyone'));
                  }

                  List<UserModel> following = snapshot.data!;
                  return ListView.builder(
                    itemCount: following.length,
                    itemBuilder: (context, index) {
                      UserModel followingUser = following[index];
                      return ListTile(
                        leading: FutureBuilder<Uint8List?>(
                          future: LocalImageService.getProfileImageForUser(
                            followingUser.uid,
                          ),
                          builder: (context, snapshot) {
                            // Check local storage first
                            if (snapshot.hasData && snapshot.data != null) {
                              return CircleAvatar(
                                backgroundImage: MemoryImage(snapshot.data!),
                                child: null,
                              );
                            }

                            // Fallback to Firestore URL
                            return CircleAvatar(
                              backgroundImage:
                                  followingUser.profileImageUrl.isNotEmpty
                                  ? NetworkImage(followingUser.profileImageUrl)
                                  : null,
                              child: followingUser.profileImageUrl.isEmpty
                                  ? const Icon(Icons.person)
                                  : null,
                            );
                          },
                        ),
                        title: Text(followingUser.username),
                        subtitle: followingUser.bio.isNotEmpty
                            ? Text(
                                followingUser.bio,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              )
                            : null,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => UserProfileScreen(
                                userId: followingUser.uid,
                                username: followingUser.username,
                              ),
                            ),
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

  void _navigateToChat(BuildContext context) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null) return;

    try {
      // Create or get chat between current user and target user
      String chatId = await _followService.createOrGetChat(
        authProvider.user!.uid,
        widget.userId,
        fromProfile: true,
      );

      if (chatId.isNotEmpty && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatListScreen(
              initialChatId: chatId,
              targetUserId: widget.userId,
              targetUsername: widget.username,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error opening chat: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _toggleFollow() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null || _isFollowLoading) return;

    // Moderator cannot follow anyone
    if (authProvider.userModel?.isModerator == true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Moderators cannot follow users'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
      return;
    }

    setState(() {
      _isFollowLoading = true;
    });

    try {
      // Get current user data to check if target is moderator
      DocumentSnapshot targetUserDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .get();

      if (!targetUserDoc.exists) return;

      final UserModel targetUser = UserModel.fromFirestore(targetUserDoc);

      // Cannot follow moderator accounts
      if (targetUser.isModerator) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cannot follow moderator accounts'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
        return;
      }

      setState(() {
        _isFollowing = !_isFollowing;
      });

      if (_isFollowing) {
        await _followService.followUser(authProvider.user!.uid, widget.userId);
      } else {
        await _followService.unfollowUser(
          authProvider.user!.uid,
          widget.userId,
        );
      }

      // Refresh auth provider data to update following list
      await authProvider.refreshUserData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isFollowing
                  ? 'Following ${targetUser.username}'
                  : 'Unfollowed ${targetUser.username}',
            ),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isFollowing = !_isFollowing; // Revert on error
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isFollowLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final bool isDarkMode = themeProvider.isDarkMode;
    final bool isOwnProfile = authProvider.user?.uid == widget.userId;
    final bool isModerator = authProvider.userModel?.isModerator ?? false;

    // Security check: Only authenticated users can view profiles
    if (authProvider.user == null) {
      return Scaffold(
        backgroundColor: isDarkMode ? AppTheme.backgroundColor : Colors.white,
        body: const Center(
          child: Text(
            'Please login to view profiles',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .snapshots(),
      builder: (context, userSnapshot) {
        debugPrint(
          'UserProfileScreen: Loading user ${widget.userId}, snapshot state: ${userSnapshot.connectionState}',
        );
        debugPrint(
          'UserProfileScreen: Has data: ${userSnapshot.hasData}, exists: ${userSnapshot.data?.exists}',
        );

        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: isDarkMode
                ? AppTheme.backgroundColor
                : Colors.white,
            appBar: AppBar(
              backgroundColor: isDarkMode
                  ? AppTheme.backgroundColor
                  : Colors.white,
              elevation: 0,
              title: Text(
                widget.username,
                style: TextStyle(
                  color: isDarkMode ? Colors.white : Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
          return Scaffold(
            backgroundColor: isDarkMode
                ? AppTheme.backgroundColor
                : Colors.white,
            appBar: AppBar(
              backgroundColor: isDarkMode
                  ? AppTheme.backgroundColor
                  : Colors.white,
              elevation: 0,
              title: Text(
                widget.username,
                style: TextStyle(
                  color: isDarkMode ? Colors.white : Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            body: Center(
              child: Text(
                'User not found',
                style: TextStyle(
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
              ),
            ),
          );
        }

        final UserModel targetUser = UserModel.fromFirestore(
          userSnapshot.data!,
        );
        final bool isModerator = targetUser.isModerator;

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('posts')
              .where('userId', isEqualTo: widget.userId)
              .where('isDeleted', isEqualTo: false)
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (context, postsSnapshot) {
            final userPosts = postsSnapshot.data?.docs ?? [];
            final postCount = userPosts.length;

            return Scaffold(
              backgroundColor: isDarkMode
                  ? AppTheme.backgroundColor
                  : Colors.white,
              appBar: AppBar(
                backgroundColor: isDarkMode
                    ? AppTheme.backgroundColor
                    : Colors.white,
                elevation: 0,
                title: Text(
                  targetUser.username,
                  style: TextStyle(
                    color: isDarkMode ? Colors.white : Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    // Profile Header
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDarkMode
                            ? AppTheme.cardBackground
                            : Colors.grey[50],
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(30),
                          bottomRight: Radius.circular(30),
                        ),
                        boxShadow: [],
                      ),
                      child: Column(
                        children: [
                          // Profile Picture and Info
                          Row(
                            children: [
                              // Profile Picture
                              FutureBuilder<Uint8List?>(
                                future:
                                    LocalImageService.getProfileImageForUser(
                                      targetUser.uid,
                                    ),
                                builder: (context, snapshot) {
                                  // Check local storage first
                                  if (snapshot.hasData &&
                                      snapshot.data != null) {
                                    return CircleAvatar(
                                      radius: 40,
                                      backgroundImage: MemoryImage(
                                        snapshot.data!,
                                      ),
                                      child: null,
                                    );
                                  }

                                  // Fallback to Firestore URL
                                  return CircleAvatar(
                                    radius: 40,
                                    backgroundColor: isDarkMode
                                        ? Colors.grey[700]
                                        : Colors.grey[300],
                                    backgroundImage:
                                        targetUser.profileImageUrl.isNotEmpty
                                        ? NetworkImage(
                                            targetUser.profileImageUrl,
                                          )
                                        : null,
                                    child: targetUser.profileImageUrl.isEmpty
                                        ? Icon(
                                            Icons.person,
                                            size: 40,
                                            color: isDarkMode
                                                ? Colors.grey[500]
                                                : Colors.grey[600],
                                          )
                                        : null,
                                  );
                                },
                              ),
                              const SizedBox(width: 16),
                              // User Info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      targetUser.username,
                                      style: TextStyle(
                                        color: isDarkMode
                                            ? Colors.white
                                            : Colors.black,
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    // Show User ID for moderators
                                    if (authProvider.userModel?.isModerator ==
                                        true) ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.grey[200],
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Text(
                                          'ID: ${widget.userId}',
                                          style: GoogleFonts.poppins(
                                            color: Colors.grey[700],
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                    ],
                                    if (targetUser.isModerator)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.purple,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: const Text(
                                          'MODERATOR',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    const SizedBox(height: 8),
                                    // Followers and Following (only for non-moderators)
                                    if (!targetUser.isModerator &&
                                        !isOwnProfile) ...[
                                      Row(
                                        children: [
                                          GestureDetector(
                                            onTap: () =>
                                                _showFollowersModal(context),
                                            child: Text(
                                              '${targetUser.followers.length} followers',
                                              style: TextStyle(
                                                color: isDarkMode
                                                    ? Colors.grey[400]
                                                    : Colors.grey[600],
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          GestureDetector(
                                            onTap: () =>
                                                _showFollowingModal(context),
                                            child: Text(
                                              '${targetUser.following.length} following',
                                              style: TextStyle(
                                                color: isDarkMode
                                                    ? Colors.grey[400]
                                                    : Colors.grey[600],
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Follow Button (only show if not own profile and neither user is moderator)
                          if (!isOwnProfile &&
                              !isModerator &&
                              !(authProvider.userModel?.isModerator == true))
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: _isFollowLoading
                                        ? null
                                        : _toggleFollow,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _isFollowing
                                          ? Colors.grey
                                          : AppTheme.primaryColor,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(25),
                                      ),
                                    ),
                                    child: _isFollowLoading
                                        ? const SizedBox(
                                            height: 16,
                                            width: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                    Colors.white,
                                                  ),
                                            ),
                                          )
                                        : Text(
                                            _isFollowing
                                                ? 'Following'
                                                : 'Follow',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  onPressed: () => _navigateToChat(context),
                                  icon: const Icon(Icons.message, size: 20),
                                  style: IconButton.styleFrom(
                                    backgroundColor: AppTheme.primaryColor,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.all(12),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(25),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          if (!isOwnProfile && isModerator)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.grey[300],
                                borderRadius: BorderRadius.circular(25),
                              ),
                              child: const Text(
                                'Moderator',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black54,
                                ),
                              ),
                            ),
                          if (!isOwnProfile &&
                              !isModerator &&
                              authProvider.userModel?.isModerator == true)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.red[100],
                                borderRadius: BorderRadius.circular(25),
                              ),
                              child: const Text(
                                'Moderators cannot follow users',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Posts Section
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Posts',
                            style: TextStyle(
                              color: isDarkMode ? Colors.white : Colors.black,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            '$postCount posts',
                            style: TextStyle(
                              color: isDarkMode
                                  ? Colors.grey[400]
                                  : Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 16),
                          // User's posts grid
                          postsSnapshot.connectionState ==
                                  ConnectionState.waiting
                              ? const SizedBox(
                                  height: 200,
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                )
                              : postsSnapshot.hasError
                              ? SizedBox(
                                  height: 200,
                                  child: Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.error_outline,
                                          size: 48,
                                          color: isDarkMode
                                              ? Colors.grey[400]
                                              : Colors.grey[600],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Error loading posts',
                                          style: TextStyle(
                                            color: isDarkMode
                                                ? Colors.grey[400]
                                                : Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : userPosts.isEmpty
                              ? SizedBox(
                                  height: 200,
                                  child: Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.photo_library_outlined,
                                          size: 48,
                                          color: isDarkMode
                                              ? Colors.grey[400]
                                              : Colors.grey[600],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'No posts yet',
                                          style: TextStyle(
                                            color: isDarkMode
                                                ? Colors.grey[400]
                                                : Colors.grey[600],
                                            fontSize: 16,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Share your first challenge!',
                                          style: TextStyle(
                                            color: isDarkMode
                                                ? Colors.grey[500]
                                                : Colors.grey[500],
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : Container(
                                  constraints: const BoxConstraints(
                                    minHeight: 200,
                                    maxHeight: 400,
                                  ),
                                  child: ListView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: userPosts.length,
                                    itemBuilder: (context, index) {
                                      final post = PostModel.fromFirestore(
                                        userPosts[index],
                                      );
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 16,
                                        ),
                                        child: PostCard(
                                          post: post,
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) =>
                                                    PostDetailScreen(
                                                      post: post,
                                                    ),
                                              ),
                                            );
                                          },
                                          onSave: () {
                                            // Handle save functionality if needed
                                          },
                                          onDelete: () {
                                            // No need to manually refresh - StreamBuilder will auto-update
                                          },
                                          isSaved:
                                              false, // You might want to implement this
                                        ),
                                      );
                                    },
                                  ),
                                ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
