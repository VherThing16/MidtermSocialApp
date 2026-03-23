import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:typed_data';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/game_provider.dart';
import '../../models/user_model.dart';
import '../../services/local_image_service.dart';
import 'edit_profile_screen.dart';
import 'followers_screen.dart';
import 'user_posts_screen.dart';
import 'points_screen.dart';
import 'level_screen.dart';
import '../moderator/game_moderation_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isDarkMode = false;
  int _postCount = 0;
  int _profileImageRefreshKey = 0; // Key to force refresh FutureBuilder
  int _userDataRefreshKey = 0; // Key to force refresh user data

  @override
  void initState() {
    super.initState();
    _fetchPostCount();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        final gameProvider = context.read<GameProvider>();
        if (gameProvider.gameScore == null) {
          gameProvider.fetchGameScore().catchError((error) {
            debugPrint('Error fetching game score: $error');
          });
        }
      } catch (e) {
        debugPrint('GameProvider initialization error: $e');
        // Handle GameProvider error gracefully - continue without game data
      }
    });
  }

  Future<void> _fetchPostCount() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null) return;

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('posts')
          .where('userId', isEqualTo: authProvider.user!.uid)
          .get();

      if (mounted) {
        setState(() {
          _postCount = snapshot.docs.length;
        });
      }
    } catch (e) {
      debugPrint('Error fetching post count: $e');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Check current theme brightness from ThemeProvider
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    if (_isDarkMode != themeProvider.isDarkMode) {
      setState(() {
        _isDarkMode = themeProvider.isDarkMode;
      });
    }
  }

  @override
  void didUpdateWidget(ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Removed automatic refresh to prevent affecting other users
  }

  void _toggleTheme(bool isDark) {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    themeProvider.setTheme(isDark);
    setState(() {
      _isDarkMode = isDark;
    });

    // Show theme change notification
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isDark ? 'Dark mode enabled' : 'Light mode enabled',
          style:
              Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.white) ??
              TextStyle(color: Colors.white),
        ),
        backgroundColor: Theme.of(context).colorScheme.secondary,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final themeProvider = Provider.of<ThemeProvider>(context);
    final theme = Theme.of(context);
    final isDarkMode = themeProvider.isDarkMode;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: theme.appBarTheme.elevation ?? 0,
        title: Text('Profile', style: theme.appBarTheme.titleTextStyle),
        actions: [
          // Theme toggle button
          Switch(
            value: _isDarkMode,
            onChanged: _toggleTheme,
            activeThumbColor: Theme.of(
              context,
            ).colorScheme.secondary.withValues(alpha: 0.3),
            inactiveThumbColor: isDarkMode
                ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7)
                : Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.7),
            inactiveTrackColor: (isDarkMode
                ? Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.3)
                : Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.3)),
          ),
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const EditProfileScreen(),
                ),
              );

              // Refresh profile data if changes were made
              if (result == true && mounted) {
                _fetchPostCount();

                // Refresh user data from Firestore to get updated username/bio
                final authProvider = Provider.of<AuthProvider>(
                  context,
                  listen: false,
                );
                await authProvider.refreshUserData();

                setState(() {
                  _profileImageRefreshKey++; // Force refresh FutureBuilder
                  _userDataRefreshKey++; // Force rebuild with updated user data
                });
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              bool? confirm = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  title: Text(
                    'Sign Out',
                    style:
                        Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ) ??
                        TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  content: Text(
                    'Are you sure you want to sign out?',
                    style:
                        Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ) ??
                        TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 16,
                        ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Sign Out'),
                    ),
                  ],
                ),
              );

              if (confirm == true) {
                await _signOut();
              }
            },
          ),
        ],
      ),
      body: authProvider.userModel == null
          ? Center(
              child: Text(
                'Please sign in to view your profile',
                style:
                    theme.textTheme.bodyMedium?.copyWith(
                      color: theme.textTheme.bodyMedium?.color?.withValues(
                        alpha: 0.7,
                      ),
                    ) ??
                    TextStyle(color: Colors.grey),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  // Enhanced Profile Header
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Theme.of(
                          context,
                        ).colorScheme.primary.withValues(alpha: 0.3),
                        width: 2,
                      ),
                    ),
                    child: Row(
                      children: [
                        // Profile picture on the left
                        Hero(
                          tag: 'profile_hero',
                          child: SizedBox(
                            width: 100,
                            height: 100,
                            child: CircleAvatar(
                              radius: 50,
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.surface,
                              child: ClipOval(child: _buildProfileImage()),
                            ),
                          ),
                        ),
                        const SizedBox(width: 20),
                        // Username, bio, and follower info on the right
                        Expanded(
                          key: ValueKey(
                            _userDataRefreshKey,
                          ), // Force rebuild when user data changes
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Username (bold and slightly bigger)
                              Text(
                                authProvider.userModel?.username ?? 'User',
                                style: isDarkMode
                                    ? Theme.of(
                                            context,
                                          ).textTheme.headlineSmall?.copyWith(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.secondary,
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                          ) ??
                                          TextStyle(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.secondary,
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                          )
                                    : Theme.of(
                                            context,
                                          ).textTheme.headlineSmall?.copyWith(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.secondary,
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                          ) ??
                                          TextStyle(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.secondary,
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                          ),
                              ),
                              const SizedBox(height: 8),
                              // Bio (smaller than username, not bold)
                              if (authProvider.userModel?.bio != null &&
                                  authProvider.userModel!.bio.isNotEmpty)
                                Text(
                                  authProvider.userModel!.bio,
                                  style: isDarkMode
                                      ? Theme.of(
                                              context,
                                            ).textTheme.bodyMedium?.copyWith(
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.secondary,
                                            ) ??
                                            TextStyle(
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.secondary,
                                            )
                                      : Theme.of(
                                              context,
                                            ).textTheme.bodyMedium?.copyWith(
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.secondary,
                                            ) ??
                                            TextStyle(
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.secondary,
                                            ),
                                ),
                              const SizedBox(height: 12),
                              // Followers and Following (smaller than above) - Only show for non-moderators
                              if (authProvider.userModel?.isModerator != true)
                                Row(
                                  children: [
                                    GestureDetector(
                                      onTap: () {
                                        if (authProvider.user != null) {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  FollowersScreen(
                                                    userId:
                                                        authProvider.user!.uid,
                                                    showFollowers: true,
                                                  ),
                                            ),
                                          );
                                        }
                                      },
                                      child: Text(
                                        '${authProvider.userModel?.followers.length ?? 0} followers',
                                        style: isDarkMode
                                            ? Theme.of(context)
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: Theme.of(
                                                          context,
                                                        ).colorScheme.secondary,
                                                      ) ??
                                                  TextStyle(
                                                    color: Theme.of(
                                                      context,
                                                    ).colorScheme.secondary,
                                                  )
                                            : Theme.of(context)
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: Theme.of(
                                                          context,
                                                        ).colorScheme.onSurface,
                                                      ) ??
                                                  TextStyle(
                                                    color: Theme.of(
                                                      context,
                                                    ).colorScheme.onSurface,
                                                  ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    GestureDetector(
                                      onTap: () {
                                        if (authProvider.user != null) {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  FollowersScreen(
                                                    userId:
                                                        authProvider.user!.uid,
                                                    showFollowers: false,
                                                  ),
                                            ),
                                          );
                                        }
                                      },
                                      child: Text(
                                        '${authProvider.userModel?.following.length ?? 0} following',
                                        style: isDarkMode
                                            ? Theme.of(context)
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: Theme.of(
                                                          context,
                                                        ).colorScheme.secondary,
                                                      ) ??
                                                  TextStyle(
                                                    color: Theme.of(
                                                      context,
                                                    ).colorScheme.secondary,
                                                  )
                                            : Theme.of(context)
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: Theme.of(
                                                          context,
                                                        ).colorScheme.secondary,
                                                      ) ??
                                                  TextStyle(
                                                    color: Theme.of(
                                                      context,
                                                    ).colorScheme.secondary,
                                                  ),
                                      ),
                                    ),
                                  ],
                                ),
                              const SizedBox(height: 12),
                              // Posts Section (for moderators)
                              if (authProvider.userModel?.isModerator == true)
                                GestureDetector(
                                  onTap: () {
                                    if (authProvider.user != null) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => UserPostsScreen(
                                            userId: authProvider.user!.uid,
                                            username:
                                                authProvider
                                                    .userModel
                                                    ?.username ??
                                                'Moderator',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.transparent,
                                      borderRadius: BorderRadius.circular(12),
                                      boxShadow: [],
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.article,
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.secondary,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            '$_postCount posts',
                                            style: isDarkMode
                                                ? Theme.of(context)
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: Theme.of(
                                                          context,
                                                        ).colorScheme.secondary,
                                                      )
                                                : Theme.of(context)
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        color: Theme.of(
                                                          context,
                                                        ).colorScheme.onSurface,
                                                      ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 12),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Enhanced Stats Section - Only show for non-moderators
                  if (authProvider.userModel?.isModerator != true)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Theme.of(
                            context,
                          ).colorScheme.secondary.withValues(alpha: 0.3),
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          // Section Title
                          Text(
                            'System Status',
                            style:
                                Theme.of(
                                  context,
                                ).textTheme.headlineSmall?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.secondary,
                                  fontWeight: FontWeight.bold,
                                ) ??
                                TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.secondary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 16),
                          // Centered row: Points, Level, and Posts
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _buildEnhancedStatItem(
                                'Points',
                                '${authProvider.userModel?.points ?? 0}',
                                Icons.emoji_events,
                                Colors.grey,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => PointsScreen(
                                        isModerator:
                                            authProvider
                                                .userModel
                                                ?.isModerator ==
                                            true,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              _buildEnhancedStatItem(
                                'Level',
                                _getUserLevel(),
                                Icons.star,
                                Colors.amber,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const LevelScreen(),
                                    ),
                                  );
                                },
                              ),
                              _buildEnhancedStatItem(
                                'Posts',
                                '$_postCount',
                                Icons.photo,
                                Colors.grey,
                                onTap: () {
                                  if (authProvider.userModel != null) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => UserPostsScreen(
                                          userId: authProvider.user!.uid,
                                          username:
                                              authProvider
                                                  .userModel
                                                  ?.username ??
                                              'User',
                                        ),
                                      ),
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 24),

                  // Moderator Access Button - Always show for moderators
                  if (authProvider.userModel?.isModerator == true)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const GameModerationScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.admin_panel_settings),
                        label: const Text('Game Moderation'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.deepPurple,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),

                  // Game Stats Section - Only show for non-moderators
                  if (authProvider.userModel?.isModerator != true)
                    Consumer<GameProvider>(
                      builder: (context, gameProvider, child) => Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Theme.of(
                              context,
                            ).colorScheme.secondary.withValues(alpha: 0.3),
                            width: 2,
                          ),
                        ),
                        child: Column(
                          children: [
                            // Section Title
                            Text(
                              'Swipe Match Stats',
                              style:
                                  Theme.of(
                                    context,
                                  ).textTheme.headlineSmall?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.secondary,
                                    fontWeight: FontWeight.bold,
                                  ) ??
                                  TextStyle(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.secondary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildEnhancedGameStat(
                                  'Total Score',
                                  '${gameProvider.gameScore?.totalScore ?? 0}',
                                  Icons.trending_up,
                                ),
                                _buildEnhancedGameStat(
                                  'Accuracy',
                                  '${gameProvider.gameScore?.accuracy.toStringAsFixed(1) ?? '0.0'}%',
                                  Icons.gps_fixed,
                                ),
                                _buildEnhancedGameStat(
                                  'Best Streak',
                                  '${gameProvider.gameScore?.streak ?? 0}',
                                  Icons.local_fire_department,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),

                  // Stats Cards
                  Row(
                    children: [
                      Expanded(
                        child: _buildInfoCard(
                          'Member Since',
                          _formatDate(
                            authProvider.userModel?.createdAt.toDate(),
                          ),
                          Icons.calendar_today,
                          Theme.of(context).colorScheme.secondary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildInfoCard(
                          'Account Type',
                          authProvider.userModel?.isModerator == true
                              ? 'Moderator'
                              : 'User',
                          authProvider.userModel?.isModerator == true
                              ? Icons.admin_panel_settings
                              : Icons.person,
                          Theme.of(context).colorScheme.secondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _buildEnhancedStatItem(
    String label,
    String value,
    IconData icon,
    Color color, {
    VoidCallback? onTap,
  }) {
    Widget statItem = Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: Theme.of(context).colorScheme.secondary,
            size: 20,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style:
              Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.secondary,
              ) ??
              TextStyle(
                color: Theme.of(context).colorScheme.secondary,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(
              context,
            ).colorScheme.secondary.withValues(alpha: 0.8),
          ),
        ),
      ],
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: statItem);
    }

    return statItem;
  }

  Widget _buildEnhancedGameStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: Theme.of(context).colorScheme.secondary,
            size: 20,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style:
              Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.secondary,
              ) ??
              TextStyle(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.secondary,
                fontSize: 16,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style:
              Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.7),
              ) ??
              TextStyle(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.7),
                fontSize: 12,
              ),
        ),
      ],
    );
  }

  Widget _buildInfoCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Builder(
      builder: (context) {
        final theme = Theme.of(context);
        final isDarkMode = theme.brightness == Brightness.dark;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.3), width: 2),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 8),
              Text(
                label,
                style: isDarkMode
                    ? theme.textTheme.bodySmall?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.7),
                      )
                    : theme.textTheme.bodySmall?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.7),
                      ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style:
                    Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ) ??
                    TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Unknown';

    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  Future<void> _signOut() async {
    try {
      debugPrint('Starting sign out process...');
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      debugPrint('Got auth provider, calling signOut...');
      await authProvider.signOut();
      debugPrint('Sign out completed successfully');

      // Clear navigation stack and navigate to root
      if (mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      }
    } catch (e) {
      debugPrint('Error signing out: $e');
    }
  }

  Widget _buildProfileImage() {
    final userModel = Provider.of<AuthProvider>(
      context,
      listen: true,
    ).userModel;
    final theme = Theme.of(context);

    // Check local storage first (highest priority)
    return FutureBuilder<Uint8List?>(
      key: ValueKey(_profileImageRefreshKey), // Force rebuild when key changes
      future: _loadLocalProfileImage(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildProfileFallback(userModel, theme);
        }

        if (snapshot.hasData && snapshot.data != null) {
          // Use local storage image
          return Image.memory(
            snapshot.data!,
            width: 100,
            height: 100,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return _buildProfileFallback(userModel, theme);
            },
          );
        }

        // Fallback to default icon if no local image
        // Final fallback
        return _buildProfileFallback(userModel, theme);
      },
    );
  }

  Widget _buildProfileFallback(UserModel? userModel, ThemeData theme) {
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        color: theme.primaryColor.withValues(alpha: 0.7),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          userModel?.username.isNotEmpty == true
              ? userModel!.username.substring(0, 1).toUpperCase()
              : 'U',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 36,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  String _getUserLevel() {
    // Extract level from currentRank or calculate from points
    final userModel = Provider.of<AuthProvider>(
      context,
      listen: false,
    ).userModel;
    if (userModel?.points != null) {
      // Simple level calculation: 1 level per 100 points
      int level = (userModel!.points / 100).floor() + 1;
      return 'Level $level';
    }
    return 'Level 1';
  }

  Future<Uint8List?> _loadLocalProfileImage() async {
    try {
      debugPrint('Loading local profile image...');
      final localImage = await LocalImageService.getProfileImage();
      debugPrint(
        'Local image result: ${localImage != null ? 'Found (${localImage.length} bytes)' : 'Not found'}',
      );
      return localImage;
    } catch (e) {
      debugPrint('Error loading local profile image: $e');
      return null;
    }
  }
}
