import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/challenge_provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/theme.dart';
import '../../widgets/challenge_card.dart';
import 'challenge_detail_screen.dart';
import 'create_challenge_screen.dart';

class ChallengeListScreen extends StatefulWidget {
  const ChallengeListScreen({super.key});

  @override
  State<ChallengeListScreen> createState() => _ChallengeListScreenState();
}

class _ChallengeListScreenState extends State<ChallengeListScreen> {
  bool _isSelectionMode = false;
  Set<String> _selectedChallenges = {};

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      if (!_isSelectionMode) {
        _selectedChallenges.clear();
      }
    });
  }

  void _toggleChallengeSelection(String challengeId) {
    setState(() {
      if (_selectedChallenges.contains(challengeId)) {
        _selectedChallenges.remove(challengeId);
      } else {
        _selectedChallenges.add(challengeId);
      }
    });
  }

  void _selectAllChallenges() {
    final challengeProvider = Provider.of<ChallengeProvider>(
      context,
      listen: false,
    );
    setState(() {
      _selectedChallenges = Set.from(
        challengeProvider.challenges.map((challenge) => challenge.id),
      );
    });
  }

  void _deselectAllChallenges() {
    setState(() {
      _selectedChallenges.clear();
    });
  }

  Future<void> _deleteSelectedChallenges() async {
    if (_selectedChallenges.isEmpty) return;

    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Delete ${_selectedChallenges.length} Challenge${_selectedChallenges.length > 1 ? 's' : ''}',
        ),
        content: Text(
          'Are you sure you want to delete ${_selectedChallenges.length} challenge${_selectedChallenges.length > 1 ? 's' : ''}? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final challengeProvider = Provider.of<ChallengeProvider>(
        context,
        listen: false,
      );

      try {
        await challengeProvider.deleteMultipleChallenges(
          _selectedChallenges.toList(),
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${_selectedChallenges.length} challenge${_selectedChallenges.length > 1 ? 's' : ''} deleted successfully',
              ),
              backgroundColor: Colors.green,
            ),
          );
          setState(() {
            _isSelectionMode = false;
            _selectedChallenges.clear();
          });
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting challenges: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  void initState() {
    super.initState();
    // Defer loading to avoid setState during build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadChallenges();
    });
  }

  Future<void> _loadChallenges() async {
    final challengeProvider = Provider.of<ChallengeProvider>(
      context,
      listen: false,
    );
    await challengeProvider.fetchChallenges();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final challengeProvider = Provider.of<ChallengeProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: _isSelectionMode
            ? Text('${_selectedChallenges.length} selected')
            : Text('Challenges', style: theme.appBarTheme.titleTextStyle),
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  setState(() {
                    _isSelectionMode = false;
                    _selectedChallenges.clear();
                  });
                },
              )
            : null,
        actions: [
          if (authProvider.userModel?.isModerator == true) ...[
            if (_isSelectionMode) ...[
              if (_selectedChallenges.length <
                  challengeProvider.challenges.length)
                IconButton(
                  icon: const Icon(Icons.select_all),
                  onPressed: _selectAllChallenges,
                  tooltip: 'Select All',
                ),
              if (_selectedChallenges.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: _deselectAllChallenges,
                  tooltip: 'Deselect All',
                ),
              if (_selectedChallenges.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: _deleteSelectedChallenges,
                  tooltip: 'Delete Selected',
                ),
            ] else
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CreateChallengeScreen(),
                    ),
                  );
                },
              ),
            if (challengeProvider.challenges.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.checklist),
                onPressed: _toggleSelectionMode,
                tooltip: 'Select Multiple',
              ),
          ],
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadChallenges,
        child: challengeProvider.isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : challengeProvider.challenges.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.emoji_events_outlined,
                      size: 64,
                      color: Colors.grey[600],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No challenges available',
                      style: AppTheme.bodyStyle.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No active challenges at the moment',
                      style: AppTheme.captionStyle.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(8),
                itemCount: challengeProvider.challenges.length,
                itemBuilder: (context, index) {
                  final challenge = challengeProvider.challenges[index];
                  final isSelected = _selectedChallenges.contains(challenge.id);

                  return ChallengeCard(
                    challenge: challenge,
                    isSelected: isSelected,
                    isSelectionMode: _isSelectionMode,
                    onTap: () {
                      if (_isSelectionMode) {
                        _toggleChallengeSelection(challenge.id);
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                ChallengeDetailScreen(challenge: challenge),
                          ),
                        );
                      }
                    },
                    onLongPress: () {
                      if (authProvider.userModel?.isModerator == true) {
                        setState(() {
                          _isSelectionMode = true;
                          _selectedChallenges.add(challenge.id);
                        });
                      }
                    },
                    onSelectionChanged: (selected) {
                      _toggleChallengeSelection(challenge.id);
                    },
                  );
                },
              ),
      ),
    );
  }
}
