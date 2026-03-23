import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/notification_provider.dart';
import '../../core/constants.dart';
import 'feed_screen.dart';
import '../saved/saved_screen.dart';
import '../challenge/challenge_list_screen.dart';
import '../chat/chat_list_screen.dart';
import '../profile/profile_screen.dart';
import '../game/game_selection_screen.dart';
import '../moderator/moderator_broadcast_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // Initialize notifications when user is authenticated
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.user != null) {
        final notificationProvider = Provider.of<NotificationProvider>(
          context,
          listen: false,
        );
        notificationProvider.fetchNotifications();
      }
    });
  }

  final List<Widget> _screens = [
    const FeedScreen(),
    const GameSelectionScreen(), // Game selection screen
    const ChallengeListScreen(), // Moved challenges up for ORV theme
    const SavedScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final notificationProvider = Provider.of<NotificationProvider>(context);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: theme.appBarTheme.elevation ?? 0,
        title: Row(
          children: [
            // StarStream Logo and Brand
            Image.asset(
              'assets/images/starstream_logo.png',
              height: 28,
              width: 28,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(Icons.star, color: Colors.blue, size: 28);
              },
            ),
            const SizedBox(width: 6),
            Text(
              'StarStream',
              style:
                  theme.appBarTheme.titleTextStyle?.copyWith(fontSize: 18) ??
                  const TextStyle(
                    color: Colors.blue,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
        centerTitle: false,
        actions: [
          // Search button (Pinterest style)
          IconButton(
            icon: Icon(Icons.search, color: theme.appBarTheme.iconTheme?.color),
            onPressed: () {
              // TODO: Implement search
            },
          ),
          // Chat button
          IconButton(
            icon: Icon(
              Icons.chat_outlined,
              color: theme.appBarTheme.iconTheme?.color,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ChatListScreen()),
              );
            },
          ),
          // Notifications button with badge
          Stack(
            children: [
              IconButton(
                icon: Icon(
                  Icons.notifications_outlined,
                  color: theme.appBarTheme.iconTheme?.color,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const NotificationsScreen(),
                    ),
                  );
                },
              ),
              if (notificationProvider.unreadCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      notificationProvider.unreadCount > 99
                          ? '99+'
                          : '${notificationProvider.unreadCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          // Moderator panel (if applicable)
          if (authProvider.userModel?.isModerator == true) ...[
            IconButton(
              icon: Icon(
                Icons.broadcast_on_personal_outlined,
                color: theme.appBarTheme.iconTheme?.color,
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ModeratorBroadcastScreen(),
                  ),
                );
              },
              tooltip: 'Broadcast Message',
            ),
            IconButton(
              icon: Icon(
                Icons.admin_panel_settings_outlined,
                color: theme.appBarTheme.iconTheme?.color,
              ),
              onPressed: () {
                Navigator.pushNamed(context, AppRoutes.moderatorPanel);
              },
            ),
          ],
        ],
      ),
      body: IndexedStack(index: _currentIndex, children: _screens),
      floatingActionButton: null, // Removed redundant "Play Game" button
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: theme.bottomNavigationBarTheme.backgroundColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: theme.bottomNavigationBarTheme.selectedItemColor,
          unselectedItemColor:
              theme.bottomNavigationBarTheme.unselectedItemColor,
          selectedFontSize: 12,
          unselectedFontSize: 12,
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.home_outlined),
              activeIcon: const Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.games_outlined),
              activeIcon: const Icon(Icons.games),
              label: 'Game',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.emoji_events_outlined),
              activeIcon: const Icon(Icons.emoji_events),
              label: 'Challenges',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.bookmark_outline),
              activeIcon: const Icon(Icons.bookmark),
              label: 'Saved',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.person_outline),
              activeIcon: const Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
