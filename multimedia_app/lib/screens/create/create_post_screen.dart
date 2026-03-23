import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'dart:convert';
import '../../models/post_model.dart';
import '../../models/challenge_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/challenge_provider.dart';
import '../../services/firestore_service.dart';
import '../../core/theme.dart';
import '../../screens/home/post_detail_screen.dart';

class CreatePostScreen extends StatefulWidget {
  final File? initialMediaFile;
  final String? initialMediaType;
  final Uint8List? webFileBytes;
  final String? webFileName;
  final String? challengeId;
  final ChallengeModel? challenge;
  final bool isOfficialModPost;

  const CreatePostScreen({
    super.key,
    this.initialMediaFile,
    this.initialMediaType,
    this.webFileBytes,
    this.webFileName,
    this.challengeId,
    this.challenge,
    this.isOfficialModPost = false,
  });

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _captionController = TextEditingController();
  final FirestoreService _firestoreService = FirestoreService();

  File? _localMediaFile;
  String _mediaType = '';
  bool _isLoading = false;
  List<ChallengeModel> _availableChallenges = [];
  String? _selectedChallengeId;

  // Web-specific file handling
  Uint8List? _webFileBytes;
  String? _webFileName;

  @override
  void initState() {
    super.initState();
    _loadChallenges();
    _handleInitialMediaFile();

    // Set initial values from widget properties
    if (widget.challengeId != null) {
      _selectedChallengeId = widget.challengeId;
    }
  }

  Future<void> _handleInitialMediaFile() async {
    if ((widget.initialMediaFile != null || widget.webFileBytes != null) &&
        widget.initialMediaType != null) {
      try {
        // Only handle images now
        if (widget.initialMediaType == 'image') {
          if (mounted) {
            setState(() {
              _localMediaFile = widget.initialMediaFile;
              _mediaType = widget.initialMediaType!;
              // Store web file info for later use
              _webFileBytes = widget.webFileBytes;
              _webFileName = widget.webFileName;
            });
          }
        }
      } catch (e) {
        debugPrint('Error handling initial media file: $e');
      }
    }
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _loadChallenges() async {
    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('challenges')
          .where('deadline', isGreaterThan: Timestamp.now())
          .orderBy('deadline')
          .get();

      setState(() {
        _availableChallenges = snapshot.docs
            .map((doc) => ChallengeModel.fromFirestore(doc))
            .toList();
      });
    } catch (e) {
      debugPrint('Error loading challenges: $e');
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppTheme.errorColor),
      );
    }
  }

  bool _hasUnsavedContent() {
    bool hasMedia = _localMediaFile != null || _webFileBytes != null;
    bool hasCaption = _captionController.text.trim().isNotEmpty;
    bool hasChallenge = _selectedChallengeId != null;

    debugPrint('=== Unsaved Content Check ===');
    debugPrint('Has local media file: ${_localMediaFile != null}');
    debugPrint('Has web file bytes: ${_webFileBytes != null}');
    debugPrint(
      'Has caption: $hasCaption (text: "${_captionController.text.trim()}")',
    );
    debugPrint('Has challenge: $hasChallenge');
    debugPrint('Should show dialog: ${hasMedia || hasCaption || hasChallenge}');

    return hasMedia || hasCaption || hasChallenge;
  }

  Future<void> _onBackPressed() async {
    debugPrint('=== Back Button Pressed ===');

    if (!_hasUnsavedContent()) {
      debugPrint('No unsaved content, navigating directly to home');
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
      return;
    }

    debugPrint('Has unsaved content, showing confirmation dialog');
    final shouldDiscard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(
          'Discard Post?',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
        content: Text(
          'You have unsaved changes. Are you sure you want to discard this post?',
          style:
              Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ) ??
              TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 16,
              ),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              'Continue Editing',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Discard',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );

    debugPrint('Dialog result: $shouldDiscard');

    if (shouldDiscard == true && mounted) {
      debugPrint('User chose to discard, navigating to home');
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
    } else {
      debugPrint('User chose to continue editing or dialog was cancelled');
    }
  }

  Future<void> _createPost() async {
    debugPrint('=== CREATE POST START ===');

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user == null) {
      debugPrint('ERROR: No authenticated user');
      return;
    }

    // Check if user is moderator
    bool isModerator = authProvider.userModel?.isModerator ?? false;
    debugPrint('User is moderator: $isModerator');

    // Validate post content
    if (_captionController.text.trim().isEmpty) {
      _showError('Please enter a caption');
      return;
    }

    // Regular users must post images
    if (_localMediaFile == null && _webFileBytes == null) {
      debugPrint('ERROR: No media file found');
      _showError('Please select a photo to post');
      return;
    }

    debugPrint(
      'Media found - Local file: $_localMediaFile != null, Web bytes: $_webFileBytes != null',
    );

    setState(() {
      _isLoading = true;
    });

    try {
      debugPrint('User authenticated: ${authProvider.user!.uid}');
      debugPrint(
        'User model username: ${authProvider.userModel?.username ?? "NULL"}',
      );

      String? mediaUrl;

      // Capture challenge provider before async operations
      final challengeProvider = _selectedChallengeId != null
          ? Provider.of<ChallengeProvider>(context, listen: false)
          : null;

      // Handle media upload for regular users
      if (!isModerator) {
        // Create file object for processing
        XFile mediaFile;
        if (kIsWeb && _webFileBytes != null) {
          debugPrint('Creating web file from bytes');
          mediaFile = XFile.fromData(_webFileBytes!, name: _webFileName);
        } else {
          debugPrint('Creating file from local path: $_localMediaFile!.path');
          mediaFile = XFile(_localMediaFile!.path);
        }

        // Show appropriate message for large files
        int fileSize = await mediaFile.length();
        debugPrint(
          'File size: $fileSize bytes (${(fileSize / 1024 / 1024).toStringAsFixed(2)} MB)',
        );

        if (fileSize > 7 * 1024 * 1024) {
          // 7MB (increased for reliability)
          debugPrint('Large file detected, showing warning');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Processing large file... This may take a moment.',
                ),
                backgroundColor: Colors.orange,
                duration: Duration(seconds: 3),
              ),
            );
          }
        }

        // Upload media using local storage
        if (_mediaType == 'image') {
          debugPrint('Starting image save to local storage...');

          try {
            // Show save progress message
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Uploading image...'),
                  backgroundColor: Colors.blue,
                  duration: Duration(seconds: 2),
                ),
              );
            }

            // For web: Store as base64 in local storage
            if (kIsWeb && _webFileBytes != null) {
              String base64String = base64Encode(_webFileBytes!);
              mediaUrl = 'data:image/jpeg;base64,$base64String';
              debugPrint('Image converted to base64 for web');
            }
            // For mobile: Store file locally and get path
            else if (_localMediaFile != null) {
              mediaUrl = _localMediaFile!.path;
              debugPrint('Image stored locally at: $mediaUrl');
            }

            // Show success message
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Image saved successfully!'),
                  backgroundColor: Colors.green,
                  duration: Duration(seconds: 1),
                ),
              );
            }
          } catch (e) {
            debugPrint('ERROR during image save: $e');

            // Show user-friendly error message
            String errorMessage = 'Failed to save image';
            if (e.toString().contains('permission')) {
              errorMessage =
                  'Permission denied. Please check your storage settings.';
            } else if (e.toString().contains('space')) {
              errorMessage = 'Not enough storage space.';
            }

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(errorMessage),
                  backgroundColor: AppTheme.errorColor,
                  action: SnackBarAction(
                    label: 'Retry',
                    textColor: Colors.white,
                    onPressed: () {
                      // Retry the save
                      _createPost();
                    },
                  ),
                ),
              );
            }
            rethrow;
          }

          if (mediaUrl == null || mediaUrl.isEmpty) {
            debugPrint('ERROR: Save returned null or empty path');
            throw Exception('Failed to save image');
          }
        } else {
          debugPrint('ERROR: Unsupported media type: $_mediaType');
          throw Exception('Unsupported media type: $_mediaType');
        }
      } else {
        // For moderators, no media URL needed
        mediaUrl = '';
      }

      // Create post with appropriate settings
      debugPrint('Creating PostModel object...');
      PostModel post = PostModel(
        id: '',
        userId: authProvider.user!.uid,
        caption: _captionController.text.trim().isEmpty
            ? 'No caption provided'
            : _captionController.text.trim(),
        mediaUrl: mediaUrl,
        mediaType: _mediaType,
        likeCount: 0,
        saveCount: 0,
        commentCount: 0,
        challengeId: _selectedChallengeId ?? '',
        tags: [],
        createdAt: Timestamp.now(),
      );

      debugPrint('PostModel created. Uploading to Firestore...');
      try {
        String postId = await _firestoreService.createPost(post);
        debugPrint('Post created successfully with ID: $postId');

        // Handle challenge submission if selected
        if (challengeProvider != null && _selectedChallengeId != null) {
          debugPrint('Submitting to challenge: $_selectedChallengeId');
          await challengeProvider.submitChallenge(
            _selectedChallengeId!,
            postId,
          );
        }

        if (mounted) {
          debugPrint('Showing success message');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Post created successfully!'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );

          // Navigate to the created post for all users
          debugPrint('Creating navigation post object...');
          final createdPost = PostModel(
            id: postId,
            userId: authProvider.user!.uid,
            caption: _captionController.text.trim().isEmpty
                ? ''
                : _captionController.text.trim(),
            mediaUrl: mediaUrl,
            mediaType: _mediaType,
            likeCount: 0,
            saveCount: 0,
            commentCount: 0,
            challengeId: _selectedChallengeId ?? '',
            tags: [],
            createdAt: Timestamp.now(),
          );

          debugPrint('Navigating to post detail screen...');
          if (context.mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => PostDetailScreen(post: createdPost),
              ),
            );
            debugPrint('Navigation completed');
          }
        }
      } catch (e) {
        debugPrint('ERROR during Firestore operations: $e');
        rethrow;
      }
    } catch (e) {
      debugPrint('Error creating post: $e');
      _showError('Error creating post: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authProvider = Provider.of<AuthProvider>(context);
    bool isModerator = authProvider.userModel?.isModerator ?? false;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: Text('Create Post', style: theme.appBarTheme.titleTextStyle),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: theme.appBarTheme.iconTheme?.color,
          ),
          onPressed: _onBackPressed,
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: Material(
              color: theme.brightness == Brightness.dark
                  ? AppTheme.accentColor
                  : AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap:
                    _isLoading ||
                        (!isModerator &&
                            (_localMediaFile == null &&
                                _webFileBytes == null)) ||
                        (isModerator && _captionController.text.trim().isEmpty)
                    ? null
                    : _createPost,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: _isLoading
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Post',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        )
                      : Text(
                          'Post',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Media section for all users (both regular and moderators)
              if (_localMediaFile != null || _webFileBytes != null) ...[
                Container(
                  width: double.infinity,
                  constraints: BoxConstraints(
                    minHeight: 200,
                    maxHeight: MediaQuery.of(context).size.height * 0.6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: theme.colorScheme.surface,
                    boxShadow: [
                      BoxShadow(
                        color: theme.shadowColor.withAlpha(25),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: _localMediaFile != null || _webFileBytes != null
                      ? Stack(
                          children: [
                            _mediaType == 'image'
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: kIsWeb && _webFileBytes != null
                                        ? Image.memory(
                                            _webFileBytes!,
                                            fit: BoxFit.contain,
                                            width: double.infinity,
                                            height: double.infinity,
                                            errorBuilder:
                                                (context, error, stackTrace) {
                                                  return Container(
                                                    width: double.infinity,
                                                    height: double.infinity,
                                                    color: theme
                                                        .colorScheme
                                                        .surface,
                                                    child: const Center(
                                                      child: Icon(
                                                        Icons.broken_image,
                                                        color: Colors.grey,
                                                        size: 48,
                                                      ),
                                                    ),
                                                  );
                                                },
                                          )
                                        : kIsWeb
                                        ? Image.network(
                                            _localMediaFile!.path,
                                            fit: BoxFit.contain,
                                            width: double.infinity,
                                            height: double.infinity,
                                            errorBuilder:
                                                (context, error, stackTrace) {
                                                  return Container(
                                                    width: double.infinity,
                                                    height: double.infinity,
                                                    color: theme
                                                        .colorScheme
                                                        .surface,
                                                    child: const Center(
                                                      child: Icon(
                                                        Icons.broken_image,
                                                        color: Colors.grey,
                                                        size: 48,
                                                      ),
                                                    ),
                                                  );
                                                },
                                          )
                                        : Image.file(
                                            _localMediaFile!,
                                            fit: BoxFit.contain,
                                            width: double.infinity,
                                            height: double.infinity,
                                          ),
                                  )
                                : Container(
                                    width: double.infinity,
                                    height: double.infinity,
                                    color: Colors.black,
                                    child: const Center(
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                          ],
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 72,
                              color: theme.colorScheme.onSurface.withAlpha(100),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Image will be added from feed screen',
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: theme.colorScheme.onSurface.withAlpha(
                                  150,
                                ),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Use the + button in feed to capture or select an image',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface.withAlpha(
                                  100,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 24),
              ],

              // Caption/Message section
              Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.colorScheme.outline.withValues(alpha: 0.2),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: theme.shadowColor.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: TextFormField(
                  controller: _captionController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: 'Caption',
                    hintText: 'Share your creativity...',
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(16),
                    labelStyle: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                    hintStyle: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    ),
                  ),
                  style: theme.textTheme.bodyMedium,
                  validator: (value) {
                    // Caption is required for all users
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter a caption';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Challenge section (only for regular users)
              if (!isModerator && _availableChallenges.isNotEmpty)
                Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.2),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: theme.shadowColor.withValues(alpha: 0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedChallengeId,
                    decoration: InputDecoration(
                      labelText: 'Join Challenge (Optional)',
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.all(16),
                      labelStyle: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.6,
                        ),
                      ),
                    ),
                    items: _availableChallenges.asMap().entries.map((entry) {
                      int index = entry.key;
                      ChallengeModel challenge = entry.value;
                      return DropdownMenuItem<String>(
                        value:
                            'challenge_${challenge.id}_$index', // Ensure unique value
                        child: Text(
                          '${challenge.title} (+${challenge.rewardPoints} pts)',
                          style: theme.textTheme.bodyMedium,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedChallengeId = value
                            ?.replaceFirst('challenge_', '')
                            .split('_')[0];
                      });
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
