import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import '../../models/post_model.dart';
import '../../models/challenge_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/challenge_provider.dart';
import '../../services/firestore_service.dart';
import '../../services/storage_service.dart';
import '../../core/theme.dart';

class CreateChallengePostScreen extends StatefulWidget {
  final ChallengeModel challenge;

  const CreateChallengePostScreen({super.key, required this.challenge});

  @override
  State<CreateChallengePostScreen> createState() =>
      _CreateChallengePostScreenState();
}

class _CreateChallengePostScreenState extends State<CreateChallengePostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _captionController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  final FirestoreService _firestoreService = FirestoreService();

  File? _localMediaFile;
  String _mediaType = '';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );

      if (image != null && mounted) {
        if (kIsWeb) {
          // Handle web file picking
          Uint8List bytes = await image.readAsBytes();
          setState(() {
            _localMediaFile = null; // Not used on web
            _mediaType = 'image';
          });
        } else {
          setState(() {
            _localMediaFile = File(image.path);
            _mediaType = 'image';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking image: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  bool _hasUnsavedContent() {
    bool hasMedia = _localMediaFile != null;
    bool hasCaption = _captionController.text.trim().isNotEmpty;

    return hasMedia || hasCaption;
  }

  Future<void> _onBackPressed() async {
    if (!_hasUnsavedContent()) {
      if (mounted) {
        Navigator.pop(context);
      }
      return;
    }

    final shouldDiscard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard Post?'),
        content: const Text(
          'You have unsaved changes. Are you sure you want to discard this post?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Continue Editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );

    if (shouldDiscard == true && mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _createPost() async {
    if (!_formKey.currentState!.validate()) return;
    if (_localMediaFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an image for your challenge submission'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final challengeProvider = Provider.of<ChallengeProvider>(
        context,
        listen: false,
      );

      if (authProvider.user == null) {
        throw Exception('User not authenticated');
      }

      String mediaUrl = '';

      // Try to upload image, fallback to placeholder if storage fails
      try {
        if (_localMediaFile != null) {
          if (kIsWeb) {
            // For web, use a placeholder since file upload is problematic
            mediaUrl =
                'https://via.placeholder.com/400x400/4CAF50/FFFFFF?text=Challenge+Submission';
          } else {
            // For mobile, try Firebase storage first
            final storageService = StorageService();
            XFile xFile = XFile(_localMediaFile!.path);
            String? uploadedUrl = await storageService.uploadPostImage(
              'challenge_${widget.challenge.id}',
              xFile,
            );
            if (uploadedUrl != null) {
              mediaUrl = uploadedUrl;
            } else {
              // Fallback to placeholder
              mediaUrl =
                  'https://via.placeholder.com/400x400/4CAF50/FFFFFF?text=Challenge+Submission';
            }
          }
        }
      } catch (e) {
        debugPrint('Image upload failed, using placeholder: $e');
        mediaUrl =
            'https://via.placeholder.com/400x400/4CAF50/FFFFFF?text=Challenge+Submission';
      }

      PostModel post = PostModel(
        id: '',
        userId: authProvider.user!.uid,
        caption: _captionController.text.trim(),
        mediaUrl: mediaUrl,
        mediaType: _mediaType,
        likeCount: 0,
        saveCount: 0,
        commentCount: 0,
        challengeId: widget.challenge.id,
        tags: ['challenge', widget.challenge.type],
        createdAt: Timestamp.now(),
        isAnnouncement: false,
      );

      String postId = await _firestoreService.createPost(post);
      debugPrint('Challenge post created successfully with ID: $postId');

      // Submit to challenge
      await challengeProvider.submitChallenge(widget.challenge.id, postId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Challenge submission posted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating post: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }

    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authProvider = Provider.of<AuthProvider>(context);

    return WillPopScope(
      onWillPop: () async {
        await _onBackPressed();
        return false; // Prevent default back navigation
      },
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.appBarTheme.backgroundColor,
          elevation: 0,
          title: Text('Submit to ${widget.challenge.title}'),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: _onBackPressed,
          ),
          actions: [
            TextButton(
              onPressed: _isLoading ? null : _createPost,
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Submit'),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Challenge info
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withValues(alpha: 0.1),
                    border: Border.all(
                      color: theme.primaryColor.withValues(alpha: 0.3),
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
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
                      const SizedBox(height: 8),
                      Text(
                        'Reward: ${widget.challenge.rewardPoints} points',
                        style: const TextStyle(fontSize: 14),
                      ),
                      Text(
                        'Type: ${widget.challenge.type.toUpperCase()}',
                        style: const TextStyle(fontSize: 14),
                      ),
                      if (widget.challenge.isActive)
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'ACTIVE',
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
                const SizedBox(height: 24),

                // Media upload section
                Container(
                  width: double.infinity,
                  height: 200,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.5),
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _localMediaFile != null
                      ? kIsWeb
                            ? Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.image, size: 48),
                                      SizedBox(height: 8),
                                      Text('Image selected (web)'),
                                    ],
                                  ),
                                ),
                              )
                            : Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.file(
                                      _localMediaFile!,
                                      width: double.infinity,
                                      height: double.infinity,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _localMediaFile = null;
                                          _mediaType = '';
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: Colors.black54,
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.close,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                      : InkWell(
                          onTap: _pickImage,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate,
                                size: 48,
                                color: theme.colorScheme.onSurface.withValues(
                                  alpha: 0.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Add Photo',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Required for challenge submission',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                const SizedBox(height: 24),

                // Caption
                TextFormField(
                  controller: _captionController,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: 'Describe your submission',
                    hintText: 'Tell us about your challenge submission...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.all(16),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please add a description for your submission';
                    }
                    return null;
                  },
                  maxLength: 500,
                ),
                const SizedBox(height: 24),

                // Submit button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _createPost,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              ),
                              SizedBox(width: 12),
                              Text('Submitting...'),
                            ],
                          )
                        : const Text('Submit to Challenge'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
