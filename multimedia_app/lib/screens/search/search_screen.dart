import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme.dart';
import '../../models/post_model.dart';
import '../profile/user_profile_screen.dart';
import '../home/post_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchType = 'users'; // 'users' or 'posts'
  List<DocumentSnapshot> _searchResults = [];
  List<DocumentSnapshot> _filteredResults = [];
  bool _isLoading = false;
  String _selectedFilter = 'all'; // 'all', 'verified', 'moderators'

  @override
  void initState() {
    super.initState();
    _performSearch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch() async {
    if (_searchController.text.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _filteredResults = [];
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      QuerySnapshot snapshot;

      if (_searchType == 'users') {
        snapshot = await FirebaseFirestore.instance
            .collection('users')
            .where(
              'username',
              isGreaterThanOrEqualTo: _searchController.text
                  .trim()
                  .toLowerCase(),
            )
            .orderBy('username')
            .limit(20)
            .get();
      } else if (_searchType == 'posts') {
        snapshot = await FirebaseFirestore.instance
            .collection('posts')
            .where(
              'caption',
              isGreaterThanOrEqualTo: _searchController.text
                  .trim()
                  .toLowerCase(),
            )
            .orderBy('createdAt', descending: true)
            .limit(20)
            .get();
      } else {
        // Search both
        QuerySnapshot usersSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .where(
              'username',
              isGreaterThanOrEqualTo: _searchController.text
                  .trim()
                  .toLowerCase(),
            )
            .orderBy('username')
            .limit(10)
            .get();

        QuerySnapshot postsSnapshot = await FirebaseFirestore.instance
            .collection('posts')
            .where(
              'caption',
              isGreaterThanOrEqualTo: _searchController.text
                  .trim()
                  .toLowerCase(),
            )
            .orderBy('createdAt', descending: true)
            .limit(10)
            .get();

        // Combine results
        List<DocumentSnapshot> combinedResults = [
          ...usersSnapshot.docs,
          ...postsSnapshot.docs,
        ];

        setState(() {
          _searchResults = combinedResults;
          _applyFilters();
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _searchResults = snapshot.docs;
        _applyFilters();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error searching: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _applyFilters() {
    if (_selectedFilter == 'all') {
      _filteredResults = _searchResults;
    } else if (_selectedFilter == 'verified') {
      _filteredResults = _searchResults.where((doc) {
        if (doc.data() == null) return false;

        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        return data['isVerifiedCreator'] == true;
      }).toList();
    } else if (_selectedFilter == 'moderators') {
      _filteredResults = _searchResults.where((doc) {
        if (doc.data() == null) return false;

        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        return data['isModerator'] == true;
      }).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: Text('Search', style: theme.appBarTheme.titleTextStyle),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: theme.appBarTheme.iconTheme?.color,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.search, color: theme.appBarTheme.iconTheme?.color),
            onPressed: () {
              // Trigger search when app bar search button is pressed
              _performSearch();
            },
            tooltip: 'Search',
          ),
          PopupMenuButton<String>(
            icon: Icon(
              Icons.filter_list,
              color: theme.appBarTheme.iconTheme?.color,
            ),
            onSelected: (String value) {
              setState(() {
                _selectedFilter = value;
                _applyFilters();
              });
            },
            itemBuilder: (BuildContext context) {
              return [
                PopupMenuItem<String>(value: 'all', child: Text('All')),
                PopupMenuItem<String>(
                  value: 'verified',
                  child: Text('Verified Creators'),
                ),
                PopupMenuItem<String>(
                  value: 'moderators',
                  child: Text('Moderators'),
                ),
              ];
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Type Selector
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(child: _buildSearchTypeChip('users', 'Users')),
                const SizedBox(width: 8),
                Expanded(child: _buildSearchTypeChip('posts', 'Posts')),
              ],
            ),
          ),

          // Search Input
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: _searchType == 'users'
                    ? 'Search users by username...'
                    : 'Search posts by caption...',
                prefixIcon: Icon(
                  _searchType == 'users' ? Icons.person : Icons.article,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.dividerColor),
                ),
                filled: true,
                fillColor: theme.cardColor,
              ),
              onChanged: (value) {
                if (value.isNotEmpty) {
                  _performSearch();
                }
              },
              onSubmitted: (value) {
                if (value.isNotEmpty) {
                  _performSearch();
                }
              },
            ),
          ),

          // Filter Pills
          if (_searchType == 'posts')
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _buildFilterChip('all', 'All'),
                  const SizedBox(width: 8),
                  _buildFilterChip('verified', 'Verified'),
                  const SizedBox(width: 8),
                  _buildFilterChip('moderators', 'Moderators'),
                ],
              ),
            ),

          // Results
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppTheme.primaryColor,
                      ),
                    ),
                  )
                : _filteredResults.isEmpty && _searchController.text.isNotEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _searchType == 'users'
                              ? Icons.person_search
                              : Icons.search,
                          size: 64,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _searchType == 'users'
                              ? 'No users found'
                              : 'No posts found',
                          style: AppTheme.bodyStyle.copyWith(
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _filteredResults.length,
                    itemBuilder: (context, index) {
                      DocumentSnapshot doc = _filteredResults[index];

                      if (_searchType == 'users') {
                        return _buildUserTile(doc);
                      } else {
                        return _buildPostTile(doc);
                      }
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchTypeChip(String value, String label) {
    final theme = Theme.of(context);
    final isSelected = _searchType == value;

    return GestureDetector(
      onTap: () {
        setState(() {
          _searchType = value;
          _selectedFilter = 'all';
          _applyFilters();
          _performSearch();
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor : theme.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : theme.dividerColor,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? Colors.white
                : (theme.brightness == Brightness.dark
                      ? Colors.white
                      : Colors.black),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String value, String label) {
    final theme = Theme.of(context);
    final isSelected = _selectedFilter == value;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = value;
          _applyFilters();
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor : theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : theme.dividerColor,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? Colors.white
                : (theme.brightness == Brightness.dark
                      ? Colors.white
                      : Colors.black),
            fontSize: 11,
          ),
        ),
      ),
    );
  }

  Widget _buildUserTile(DocumentSnapshot doc) {
    final theme = Theme.of(context);
    Map<String, dynamic> userData = doc.data() as Map<String, dynamic>;
    final String username = userData['username'] ?? 'Unknown';
    final String profileImageUrl = userData['profileImageUrl'] ?? '';
    final bool isVerified = userData['isVerifiedCreator'] ?? false;
    final bool isModerator = userData['isModerator'] ?? false;

    return ListTile(
      leading: CircleAvatar(
        backgroundImage: profileImageUrl.isNotEmpty
            ? NetworkImage(profileImageUrl)
            : null,
        child: profileImageUrl.isEmpty
            ? Icon(Icons.person, color: theme.textTheme.bodyMedium?.color)
            : null,
      ),
      title: Row(
        children: [
          Text(
            username,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: theme.textTheme.bodyLarge?.color,
            ),
          ),
          if (isVerified)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Icon(Icons.verified, size: 16, color: Colors.blue),
            ),
          if (isModerator)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Icon(
                Icons.admin_panel_settings,
                size: 16,
                color: Colors.purple,
              ),
            ),
        ],
      ),
      subtitle: Text(
        'View profile',
        style: TextStyle(
          color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
        ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                UserProfileScreen(userId: doc.id, username: username),
          ),
        );
      },
    );
  }

  Widget _buildPostTile(DocumentSnapshot doc) {
    final theme = Theme.of(context);
    Map<String, dynamic> postData = doc.data() as Map<String, dynamic>;
    final String caption = postData['caption'] ?? '';
    final String mediaType = postData['mediaType'] ?? '';
    final String mediaUrl = postData['mediaUrl'] ?? '';
    final Timestamp createdAt = postData['createdAt'] ?? Timestamp.now();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      elevation: 2,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  PostDetailScreen(post: PostModel.fromFirestore(doc)),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Media
            if (mediaType.isNotEmpty && mediaUrl.isNotEmpty)
              Container(
                width: double.infinity,
                height: 200,
                margin: const EdgeInsets.only(bottom: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: mediaType == 'image'
                      ? CachedNetworkImage(
                          imageUrl: mediaUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: Colors.grey[300],
                            child: Center(
                              child: Icon(Icons.image, color: Colors.grey[600]),
                            ),
                          ),
                        )
                      : Container(
                          color: Colors.grey[300],
                          child: Center(
                            child: Icon(
                              Icons.video_library,
                              color: Colors.grey[600],
                            ),
                          ),
                        ),
                ),
              ),

            // Caption
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                caption,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            // Metadata
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Icon(
                    Icons.schedule,
                    size: 16,
                    color: theme.textTheme.bodySmall?.color?.withValues(
                      alpha: 0.6,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatTimestamp(createdAt),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.textTheme.bodySmall?.color?.withValues(
                        alpha: 0.6,
                      ),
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
}
