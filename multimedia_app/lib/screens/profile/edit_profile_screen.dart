import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme.dart';
import '../../services/local_image_service.dart';
import 'camera_screen.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  Uint8List? _profileImage;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadProfileImage();
  }

  void _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        // Fetch user data from Firestore
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          final userData = userDoc.data() as Map<String, dynamic>;
          setState(() {
            _emailController.text = user.email ?? '';
            _usernameController.text = userData['username'] ?? '';
            _bioController.text = userData['bio'] ?? '';
          });
        } else {
          // Fallback to Firebase Auth email if no Firestore document
          setState(() {
            _emailController.text = user.email ?? '';
            _usernameController.text = '';
            _bioController.text = '';
          });
        }
      } catch (e) {
        debugPrint('Error loading user data: $e');
        // Fallback to basic auth data
        setState(() {
          _emailController.text = user.email ?? '';
          _usernameController.text = '';
          _bioController.text = '';
        });
      }
    }
  }

  Future<void> _loadProfileImage() async {
    try {
      debugPrint('Loading profile image...');
      final imageBytes = await LocalImageService.getProfileImage();
      if (imageBytes != null) {
        debugPrint('Profile image loaded successfully, updating UI');
        if (mounted) {
          setState(() {
            _profileImage = imageBytes;
          });
        }
      } else {
        debugPrint('No profile image found');
        if (mounted) {
          setState(() {
            _profileImage = null;
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading profile image: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Edit Profile',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Profile Picture
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppTheme.cardBackground,
              ),
              child: Stack(
                children: [
                  Center(
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.grey,
                      ),
                      child: ClipOval(
                        child: _profileImage != null
                            ? Image.memory(
                                _profileImage!,
                                width: 110,
                                height: 110,
                                fit: BoxFit.cover,
                              )
                            : const Icon(
                                Icons.person,
                                size: 60,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 5,
                    right: 5,
                    child: GestureDetector(
                      onTap: _showImageOptions,
                      child: Container(
                        width: 35,
                        height: 35,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.accentColor,
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Email Field
            Container(
              decoration: BoxDecoration(
                color: AppTheme.cardBackground,
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                controller: _emailController,
                enabled: false,
                decoration: InputDecoration(
                  labelText: 'Email',
                  labelStyle: const TextStyle(color: AppTheme.textSecondary),
                  prefixIcon: const Icon(
                    Icons.email,
                    color: AppTheme.textSecondary,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: AppTheme.cardBackground,
                ),
                style: const TextStyle(color: AppTheme.textPrimary),
              ),
            ),
            const SizedBox(height: 16),

            // Username Field
            Container(
              decoration: BoxDecoration(
                color: AppTheme.cardBackground,
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                controller: _usernameController,
                decoration: InputDecoration(
                  labelText: 'Username',
                  labelStyle: const TextStyle(color: AppTheme.textSecondary),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: AppTheme.cardBackground,
                ),
                style: const TextStyle(color: AppTheme.textPrimary),
              ),
            ),
            const SizedBox(height: 16),

            // Bio Field
            Container(
              decoration: BoxDecoration(
                color: AppTheme.cardBackground,
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                controller: _bioController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Bio',
                  labelStyle: const TextStyle(color: AppTheme.textSecondary),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: AppTheme.cardBackground,
                ),
                style: const TextStyle(color: AppTheme.textPrimary),
              ),
            ),
            const SizedBox(height: 16),

            // User ID Field
            Container(
              decoration: BoxDecoration(
                color: AppTheme.cardBackground,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: TextEditingController(
                        text: FirebaseAuth.instance.currentUser?.uid ?? 'N/A',
                      ),
                      enabled: false,
                      decoration: InputDecoration(
                        labelText: 'User ID',
                        labelStyle: const TextStyle(
                          color: AppTheme.textSecondary,
                        ),
                        prefixIcon: const Icon(
                          Icons.perm_identity,
                          color: AppTheme.textSecondary,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: AppTheme.cardBackground,
                      ),
                      style: const TextStyle(color: AppTheme.textPrimary),
                    ),
                  ),
                  IconButton(
                    onPressed: () async {
                      final userId =
                          FirebaseAuth.instance.currentUser?.uid ?? '';
                      if (userId.isNotEmpty) {
                        // Copy to clipboard
                        await Clipboard.setData(ClipboardData(text: userId));
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('User ID copied to clipboard!'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.copy, color: AppTheme.textSecondary),
                    tooltip: 'Copy User ID',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Change Password Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.cardBackground,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Change Password',
                    style: TextStyle(color: AppTheme.textPrimary, fontSize: 16),
                  ),
                  GestureDetector(
                    onTap: () {
                      // Handle change password
                    },
                    child: const Text(
                      'Change',
                      style: TextStyle(
                        color: AppTheme.accentColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Update Profile Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _updateProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accentColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Update Profile',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateProfile() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // Show loading indicator
        setState(() {
          // You could add a loading state here if needed
        });

        // Check if document exists first
        final docRef = FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid);
        final docSnapshot = await docRef.get();

        if (!docSnapshot.exists) {
          _showErrorSnackBar('User profile not found');
          return;
        }

        // Prepare update data - only include fields that have values
        Map<String, dynamic> updateData = {};

        if (_usernameController.text.trim().isNotEmpty) {
          updateData['username'] = _usernameController.text.trim();
        }

        if (_bioController.text.trim().isNotEmpty) {
          updateData['bio'] = _bioController.text.trim();
        }

        updateData['updatedAt'] = DateTime.now().toIso8601String();

        // Only update if there are actual changes
        if (updateData.isNotEmpty) {
          await docRef.update(updateData);
          _showSuccessSnackBar('Profile updated successfully');
          Navigator.pop(
            context,
            true,
          ); // Return success to refresh profile screen
        } else {
          _showErrorSnackBar('No changes to update');
        }
      }
    } catch (e) {
      debugPrint('Error updating profile: $e');
      _showErrorSnackBar('Failed to update profile');
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _showImageOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Profile Photo Options',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(
                Icons.camera_alt,
                color: AppTheme.accentColor,
              ),
              title: const Text(
                'Take a Photo',
                style: TextStyle(color: AppTheme.textPrimary),
              ),
              onTap: () {
                Navigator.pop(context);
                _takePhoto();
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_library,
                color: AppTheme.accentColor,
              ),
              title: const Text(
                'Choose Photo',
                style: TextStyle(color: AppTheme.textPrimary),
              ),
              onTap: () {
                Navigator.pop(context);
                _choosePhoto();
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text(
                'Remove Profile',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);
                _removeProfilePhoto();
              },
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Future<void> _takePhoto() async {
    try {
      final result = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (context) => const CameraScreen(onImageCaptured: null),
        ),
      );

      if (result == true && mounted) {
        // Photo was successfully captured and saved
        debugPrint('Camera returned success, reloading profile image...');

        // Add a small delay to ensure storage is updated
        await Future.delayed(const Duration(milliseconds: 100));

        // Force refresh the profile image in edit screen
        await _loadProfileImage();

        // Return to profile screen to trigger refresh there too
        if (mounted) {
          _showSuccessSnackBar('Profile photo updated');
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      debugPrint('Error taking photo: $e');
      if (mounted) {
        _showErrorSnackBar('Failed to take photo');
      }
    }
  }

  Future<void> _choosePhoto() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? photo = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (photo != null) {
        await _updateProfilePhoto(photo);
      }
    } catch (e) {
      debugPrint('Error choosing photo: $e');
      _showErrorSnackBar('Failed to choose photo');
    }
  }

  Future<void> _removeProfilePhoto() async {
    try {
      bool success = await LocalImageService.removeProfileImage();
      if (success) {
        setState(() {
          _profileImage = null;
        });
        _showSuccessSnackBar('Profile photo removed');

        // Return to profile screen to refresh
        if (mounted) {
          Navigator.pop(context, true);
        }
      } else {
        _showErrorSnackBar('Failed to remove profile photo');
      }
    } catch (e) {
      debugPrint('Error removing profile photo: $e');
      _showErrorSnackBar('Failed to remove profile photo');
    }
  }

  Future<void> _updateProfilePhoto(XFile photo) async {
    try {
      // Read image bytes
      Uint8List imageBytes = await photo.readAsBytes();

      // Upload to local database
      bool success = await LocalImageService.uploadProfilePhotoToDatabase(
        imageBytes,
      );

      if (success) {
        setState(() {
          _profileImage = imageBytes;
        });
        _showSuccessSnackBar('Profile photo uploaded to local database');

        // Force immediate refresh of profile screen
        Navigator.pop(
          context,
          true,
        ); // Return success to refresh profile screen
      } else {
        _showErrorSnackBar('Failed to upload profile photo to local database');
      }
    } catch (e) {
      debugPrint('Error updating profile photo: $e');
      _showErrorSnackBar('Failed to update profile photo');
    }
  }

  void _showSuccessSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppTheme.successColor,
        ),
      );
    }
  }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppTheme.errorColor),
      );
    }
  }
}
