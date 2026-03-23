import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import '../../providers/saved_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/post_model.dart';
import '../../widgets/post_card.dart';
import '../home/post_detail_screen.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  @override
  void initState() {
    super.initState();
    // Defer loading to avoid setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSavedPosts();
    });
  }

  Future<void> _loadSavedPosts() async {
    final savedProvider = Provider.of<SavedProvider>(context, listen: false);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    if (authProvider.user == null) return;

    try {
      await savedProvider.fetchSavedPosts();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading saved posts: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authProvider = Provider.of<AuthProvider>(context);

    if (authProvider.user == null) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.appBarTheme.backgroundColor,
          elevation: 0,
          title: Text('Saved Posts', style: theme.appBarTheme.titleTextStyle),
        ),
        body: Center(
          child: Text(
            'Please sign in to view saved posts',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: Consumer<SavedProvider>(
          builder: (context, savedProvider, child) {
            return Text(
              'Saved Posts (${savedProvider.savedCount})',
              style: theme.appBarTheme.titleTextStyle,
            );
          },
        ),
        actions: [
          Consumer<SavedProvider>(
            builder: (context, savedProvider, child) {
              if (savedProvider.savedCount > 0) {
                return IconButton(
                  icon: Icon(
                    Icons.clear_all,
                    color: theme.appBarTheme.iconTheme?.color,
                  ),
                  onPressed: () async {
                    bool? confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Clear All Saved'),
                        content: const Text(
                          'Are you sure you want to clear all saved posts?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Clear'),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      await savedProvider.clearSaved();
                    }
                  },
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: Consumer<SavedProvider>(
        builder: (context, savedProvider, child) {
          if (savedProvider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            );
          }

          if (savedProvider.savedPostIds.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.bookmark_border,
                    size: 64,
                    color: theme.iconTheme.color?.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No saved posts yet',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Save posts you love to see them here',
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => savedProvider.fetchSavedPosts(),
            child: MasonryGridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              itemCount: savedProvider.savedPostIds.length,
              itemBuilder: (context, index) {
                String postId = savedProvider.savedPostIds.elementAt(index);

                return FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance
                      .collection('posts')
                      .doc(postId)
                      .get(),
                  builder: (context, snapshot) {
                    // Debug information
                    debugPrint('Loading post: $postId');
                    debugPrint('Snapshot has data: ${snapshot.hasData}');
                    debugPrint('Snapshot exists: ${snapshot.data?.exists}');
                    debugPrint('Connection state: ${snapshot.connectionState}');

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Container(
                        height: 200,
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(child: CircularProgressIndicator()),
                      );
                    }

                    if (snapshot.hasError) {
                      return Container(
                        height: 100,
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            'Error loading post',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.red,
                            ),
                          ),
                        ),
                      );
                    }

                    if (!snapshot.hasData || !snapshot.data!.exists) {
                      // Automatically remove orphaned saved post reference
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        savedProvider.toggleSave(postId);
                      });

                      return const SizedBox.shrink(); // Hide the card instead of showing error
                    }

                    PostModel post = PostModel.fromFirestore(snapshot.data!);

                    // Don't show deleted posts in saved list
                    if (post.isDeleted) {
                      // Remove from saved list if post is deleted
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        savedProvider.toggleSave(postId);
                      });

                      return const SizedBox.shrink();
                    }

                    return PostCard(
                      post: post,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PostDetailScreen(post: post),
                          ),
                        );
                      },
                      onSave: () {
                        savedProvider.toggleSave(post.id);
                      },
                      onDelete: () {
                        // Refresh the saved posts list after deletion
                        savedProvider.fetchSavedPosts();
                      },
                      isSaved: savedProvider.isSaved(post.id),
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}
