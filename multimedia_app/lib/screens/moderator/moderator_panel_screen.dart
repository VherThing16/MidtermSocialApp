import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../providers/challenge_provider.dart';
import '../../providers/auth_provider.dart' as app_auth;
import '../../core/theme.dart';

class ModeratorPanelScreen extends StatefulWidget {
  const ModeratorPanelScreen({super.key});

  @override
  State<ModeratorPanelScreen> createState() => _ModeratorPanelScreenState();
}

class _ModeratorPanelScreenState extends State<ModeratorPanelScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadPendingSubmissions();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadPendingSubmissions() async {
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

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: Text('Moderator Panel', style: theme.appBarTheme.titleTextStyle),
      ),
      body: challengeProvider.isLoading
          ? const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withValues(alpha: 0.1),
                    border: Border.all(
                      color: theme.brightness == Brightness.dark
                          ? Colors.grey.withValues(alpha: 0.3)
                          : Colors.grey,
                    ), // Lighter border for dark mode
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.admin_panel_settings,
                        color: theme.brightness == Brightness.dark
                            ? Colors.grey[400] // Lighter gray for dark mode
                            : Colors.blue[600], // Blue for light mode
                        size: 32,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Moderator Access',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.brightness == Brightness.dark
                                    ? Colors
                                          .white // White text for dark mode
                                    : Colors
                                          .blue[600], // Blue text for light mode
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Review challenge submissions and bug reports',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.brightness == Brightness.dark
                                    ? Colors
                                          .grey[300] // Light gray for dark mode
                                    : Colors
                                          .blue[700], // Darker blue for light mode
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TabBar(
                  controller: _tabController,
                  tabs: const [
                    Tab(icon: Icon(Icons.pending_actions), text: 'Submissions'),
                    Tab(icon: Icon(Icons.bug_report), text: 'Bug Reports'),
                  ],
                  labelColor: theme.brightness == Brightness.dark
                      ? Colors.white70
                      : theme.textTheme.bodySmall?.color,
                  unselectedLabelColor: theme.brightness == Brightness.dark
                      ? Colors.white70
                      : theme.textTheme.bodySmall?.color,
                  indicator: UnderlineTabIndicator(
                    borderSide: BorderSide(
                      color: theme.primaryColor,
                      width: 2.0,
                    ),
                  ),
                  indicatorColor: theme.primaryColor,
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildSubmissionsTab(challengeProvider, theme),
                      _buildReportsTab(theme),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildSubmissionCard(submission) {
    return Builder(
      builder: (context) {
        final theme = Theme.of(context);

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: theme.primaryColor,
                      child: const Icon(Icons.person, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'User ID: ${submission.userId}',
                            style: theme.textTheme.bodyMedium,
                          ),
                          Text(
                            'Challenge ID: ${submission.challengeId}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.1),
                        border: Border.all(color: Colors.orange),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Pending',
                        style: AppTheme.captionStyle.copyWith(
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Submitted: ${_formatDate(submission.createdAt)}',
                  style: AppTheme.captionStyle,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          bool? confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Approve Submission'),
                              content: const Text(
                                'Are you sure you want to approve this submission?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Approve'),
                                ),
                              ],
                            ),
                          );

                          if (confirm == true) {
                            final challengeProvider =
                                Provider.of<ChallengeProvider>(
                                  context,
                                  listen: false,
                                );
                            final scaffoldContext = context;
                            await challengeProvider.updateSubmissionStatus(
                              submission.id,
                              'Approved',
                            );

                            if (mounted) {
                              ScaffoldMessenger.of(
                                scaffoldContext,
                              ).showSnackBar(
                                const SnackBar(
                                  content: Text('Submission approved!'),
                                  backgroundColor: AppTheme.successColor,
                                ),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.check),
                        label: const Text('Approve'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.successColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          bool? confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Reject Submission'),
                              content: const Text(
                                'Are you sure you want to reject this submission?',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Reject'),
                                ),
                              ],
                            ),
                          );

                          if (confirm == true) {
                            final challengeProvider =
                                Provider.of<ChallengeProvider>(
                                  context,
                                  listen: false,
                                );
                            final scaffoldContext = context;
                            await challengeProvider.updateSubmissionStatus(
                              submission.id,
                              'Rejected',
                            );

                            if (mounted) {
                              ScaffoldMessenger.of(
                                scaffoldContext,
                              ).showSnackBar(
                                const SnackBar(
                                  content: Text('Submission rejected'),
                                  backgroundColor: AppTheme.errorColor,
                                ),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.close),
                        label: const Text('Reject'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.errorColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSubmissionsTab(
    ChallengeProvider challengeProvider,
    ThemeData theme,
  ) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(
                Icons.pending_actions,
                color: theme.brightness == Brightness.dark
                    ? Colors.grey[400]
                    : Colors.blue[600],
              ),
              const SizedBox(width: 8),
              Text(
                'Pending Submissions',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.brightness == Brightness.dark
                      ? Colors
                            .white // White text for dark mode
                      : Colors.blue[600], // Blue text for light mode
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: theme.primaryColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${challengeProvider.getPendingSubmissions().length}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: challengeProvider.getPendingSubmissions().isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.check_circle,
                        size: 64,
                        color: theme.brightness == Brightness.dark
                            ? Colors.grey[400] // Lighter gray for dark mode
                            : Colors.blue[600], // Blue for light mode
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'All caught up!',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.brightness == Brightness.dark
                              ? Colors
                                    .white // White text for dark mode
                              : Colors.blue[600], // Blue text for light mode
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No pending submissions to review',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.brightness == Brightness.dark
                              ? Colors.white70
                              : theme.textTheme.bodyMedium?.color?.withValues(
                                  alpha: 0.7,
                                ),
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: challengeProvider.getPendingSubmissions().length,
                  itemBuilder: (context, index) {
                    final submission = challengeProvider
                        .getPendingSubmissions()[index];
                    return _buildSubmissionCard(submission);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildReportsTab(ThemeData theme) {
    final authProvider = Provider.of<app_auth.AuthProvider>(context);
    final bool isModerator = authProvider.userModel?.isModerator ?? false;
    final bool isAdmin =
        authProvider.user?.email?.contains('admin') ==
        true; // Simple admin check

    // If user is not moderator or admin, show access denied
    if (!isModerator && !isAdmin) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.block, size: 64, color: theme.primaryColor),
            const SizedBox(height: 16),
            Text(
              'Access Denied',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.brightness == Brightness.dark
                    ? Colors.white
                    : theme.primaryColor,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You need moderator or admin privileges to view bug reports',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.brightness == Brightness.dark
                    ? Colors.white70
                    : theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('reports')
          .where('status', isEqualTo: 'pending')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                Text(
                  'Error loading reports',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.red,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Please check your permissions and try again',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.brightness == Brightness.dark
                        ? Colors.white70
                        : theme.textTheme.bodyMedium?.color?.withValues(
                            alpha: 0.7,
                          ),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    // Refresh the stream by rebuilding
                    setState(() {});
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final reports = snapshot.data?.docs ?? [];

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Icon(
                    Icons.bug_report,
                    color: theme.brightness == Brightness.dark
                        ? Colors.purple[300]
                        : theme.primaryColor,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Pending Bug Reports',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.brightness == Brightness.dark
                          ? Colors
                                .white // White text for dark mode
                          : Colors.blue[600], // Blue text for light mode
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color:
                          Colors.grey[500], // Lighter background for dark mode
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${reports.length}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: reports.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.bug_report,
                            size: 64,
                            color: theme.brightness == Brightness.dark
                                ? Colors.grey[400] // Lighter gray for dark mode
                                : Colors.blue[600], // Blue for light mode
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No bug reports!',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.brightness == Brightness.dark
                                  ? Colors
                                        .white // White text for dark mode
                                  : Colors
                                        .blue[600], // Blue text for light mode
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'No pending bug reports to review',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.brightness == Brightness.dark
                                  ? Colors.white70
                                  : theme.textTheme.bodyMedium?.color
                                        ?.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: reports.length,
                      itemBuilder: (context, index) {
                        final report = reports[index];
                        return _buildReportCard(report, theme);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildReportCard(DocumentSnapshot report, ThemeData theme) {
    final reportData = report.data() as Map<String, dynamic>;
    final reportType = reportData['reportType'] as String? ?? 'unknown';
    final content = reportData['content'] as String? ?? '';
    final createdAt = reportData['createdAt'] as Timestamp?;
    final senderId = reportData['senderId'] as String? ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: _getReportTypeColor(reportType),
                  child: Icon(
                    _getReportTypeIcon(reportType),
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reportType.replaceAll('_', ' ').toUpperCase(),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: _getReportTypeColor(reportType),
                        ),
                      ),
                      Text('From: $senderId', style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    border: Border.all(color: Colors.orange),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Pending',
                    style: AppTheme.captionStyle.copyWith(
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              content,
              style: theme.textTheme.bodyMedium,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Text(
              'Submitted: ${_formatDate(createdAt?.toDate())}',
              style: AppTheme.captionStyle,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _markReportAsResolved(report.id, true),
                    icon: const Icon(Icons.check),
                    label: const Text('Resolve'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.successColor,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _viewReportDetails(reportData),
                    icon: const Icon(Icons.visibility),
                    label: const Text('View Details'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getReportTypeColor(String reportType) {
    switch (reportType) {
      case 'bug_report':
        return Colors.red;
      case 'user_report':
        return Colors.orange;
      case 'content_report':
        return Colors.purple;
      case 'inquiry':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  IconData _getReportTypeIcon(String reportType) {
    switch (reportType) {
      case 'bug_report':
        return Icons.bug_report;
      case 'user_report':
        return Icons.person_off;
      case 'content_report':
        return Icons.content_paste_off;
      case 'inquiry':
        return Icons.help;
      default:
        return Icons.report;
    }
  }

  Future<void> _markReportAsResolved(String reportId, bool isResolved) async {
    try {
      await FirebaseFirestore.instance
          .collection('reports')
          .doc(reportId)
          .update({
            'status': isResolved ? 'resolved' : 'pending',
            'isResolved': isResolved,
            'resolvedAt': isResolved ? Timestamp.now() : null,
            'resolvedBy': FirebaseAuth.instance.currentUser?.uid,
          });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isResolved
                  ? 'Report marked as resolved'
                  : 'Report marked as pending',
            ),
            backgroundColor: isResolved
                ? AppTheme.successColor
                : AppTheme.errorColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating report: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _viewReportDetails(Map<String, dynamic> reportData) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Report Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Type: ${reportData['reportType']?.toString().replaceAll('_', ' ').toUpperCase() ?? 'UNKNOWN'}',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'From: ${reportData['senderId'] ?? 'Unknown'}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Submitted: ${_formatDate((reportData['createdAt'] as Timestamp?)?.toDate())}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Text('Content:', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              Text(
                reportData['content']?.toString() ?? 'No content',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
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

    return '${months[date.month - 1]} ${date.day}, ${date.year} at ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}
