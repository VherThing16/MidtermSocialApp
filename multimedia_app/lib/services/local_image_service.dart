import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:firebase_auth/firebase_auth.dart';
// Conditional import for web platform
import 'dart:html' as html show window;
import 'package:image_picker/image_picker.dart';

/// Service for handling local image storage
class LocalImageService {
  static String? _cachedProfileImage;
  static String? _cachedUserId;

  static const String _profileImageKey = 'profile_image';

  // Helper method to get user-specific key
  static String _getUserSpecificKey(String baseKey) {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && user.uid.isNotEmpty) {
      final userSpecificKey = '${baseKey}_${user.uid}';
      debugPrint(
        'Generated user-specific key: $userSpecificKey for user: ${user.uid}',
      );
      return userSpecificKey;
    }
    debugPrint('Warning: User not authenticated, using base key: $baseKey');
    return baseKey;
  }

  // Save image to local storage (for storage_service compatibility)
  static Future<String?> saveImageToLocal(XFile imageFile) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        debugPrint('No authenticated user, cannot save image');
        return null;
      }

      Uint8List imageBytes = await imageFile.readAsBytes();
      String base64Image = base64Encode(imageBytes);
      final userSpecificKey = _getUserSpecificKey('image_${imageFile.name}');

      if (kIsWeb) {
        html.window.localStorage[userSpecificKey] = base64Image;
        debugPrint('Web: Image saved to localStorage');
      } else {
        // For mobile platforms, use SharedPreferences
        debugPrint(
          'Mobile: Image saving requires SharedPreferences implementation',
        );
      }

      return imageFile.path;
    } catch (e) {
      debugPrint('Error saving image: $e');
      return null;
    }
  }

  // Aggressive localStorage save with multiple APIs
  static Future<bool> _saveToAggressiveLocalStorage(
    String key,
    String value,
  ) async {
    try {
      // Method 1: Standard localStorage
      html.window.localStorage[key] = value;

      // Method 2: Force persistence by setting multiple times
      for (int i = 0; i < 3; i++) {
        html.window.localStorage[key] = value;
      }

      // Method 3: Set with different key patterns for redundancy
      final variations = [
        key,
        'backup_$key',
        'persistent_$key',
        'starstream_$key',
        'user_$key',
        'profile_$key',
        'img_$key',
        'data_$key',
      ];

      for (final variant in variations) {
        html.window.localStorage[variant] = value;
      }

      debugPrint(
        'Aggressive localStorage: Saved to $key and ${variations.length} variants',
      );
      return true;
    } catch (e) {
      debugPrint('Aggressive localStorage save failed: $e');
      return false;
    }
  }

  // Aggressive localStorage get with multiple fallbacks
  static Future<String?> _getFromAggressiveLocalStorage(String key) async {
    try {
      // Method 1: Try standard key first
      String? value = html.window.localStorage[key];
      if (value != null && value.isNotEmpty) {
        debugPrint('Aggressive localStorage: Found in primary key: $key');
        return value;
      }

      // Method 2: Try all variations
      final variations = [
        'backup_$key',
        'persistent_$key',
        'starstream_$key',
        'user_$key',
        'profile_$key',
        'img_$key',
        'data_$key',
      ];

      for (final variant in variations) {
        value = html.window.localStorage[variant];
        if (value != null && value.isNotEmpty) {
          debugPrint('Aggressive localStorage: Found in variant: $variant');
          return value;
        }
      }

      // Method 3: Try to find any key containing the base pattern
      final basePattern = key.split('_').last;
      for (int i = 0; i < html.window.localStorage.length; i++) {
        final storageKey = html.window.localStorage.keys.elementAt(i);
        if (storageKey.contains(basePattern) &&
            storageKey.contains('profile')) {
          value = html.window.localStorage[storageKey];
          if (value != null && value.isNotEmpty) {
            debugPrint(
              'Aggressive localStorage: Found in pattern match: $storageKey',
            );
            return value;
          }
        }
      }

      debugPrint('Aggressive localStorage: Not found for key: $key');
      return null;
    } catch (e) {
      debugPrint('Aggressive localStorage get failed: $e');
      return null;
    }
  }

  // Upload profile photo to local database with enhanced persistence
  static Future<bool> uploadProfilePhotoToDatabase(Uint8List imageBytes) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        debugPrint(
          'No authenticated user, cannot upload profile photo to local database',
        );
        return false;
      }

      debugPrint(
        'Starting profile photo upload to local database for user: ${user.uid}',
      );
      debugPrint('Image size: ${imageBytes.length} bytes');

      // Convert to base64 for storage
      String base64Image = base64Encode(imageBytes);

      // Use aggressive local storage with multiple keys for reliability
      bool uploadSuccess = await _saveToAggressiveLocalStorage(
        _getUserSpecificKey(_profileImageKey),
        base64Image,
      );

      if (uploadSuccess) {
        debugPrint('Profile photo successfully uploaded to local database');

        // Update cache
        _cachedProfileImage = base64Image;
        _cachedUserId = user.uid;

        return true;
      } else {
        debugPrint('Failed to upload profile photo to local database');
        return false;
      }
    } catch (e) {
      debugPrint('Error uploading profile photo to local database: $e');
      return false;
    }
  }

  // Save profile image to local storage with aggressive persistence
  static Future<bool> saveProfileImage(Uint8List imageBytes) async {
    return await uploadProfilePhotoToDatabase(imageBytes);
  }

  // Get profile image from local storage with aggressive retrieval
  static Future<Uint8List?> getProfileImage() async {
    // This method gets the current authenticated user's profile image
    return await getProfileImageForUser(null);
  }

  // Get profile image for a specific user by user ID
  static Future<Uint8List?> getProfileImageForUser(String? userId) async {
    try {
      final targetUserId = userId ?? FirebaseAuth.instance.currentUser?.uid;
      if (targetUserId == null || targetUserId.isEmpty) {
        debugPrint('No user ID provided, cannot get profile image');
        return null;
      }

      // Check cache first (only for current user)
      if (userId == null &&
          _cachedProfileImage != null &&
          _cachedUserId == targetUserId) {
        debugPrint('Returning cached profile image for user: $targetUserId');
        return base64Decode(_cachedProfileImage!);
      }

      String? base64Image;
      final userSpecificKey = 'profile_image_$targetUserId';

      if (kIsWeb) {
        debugPrint(
          'Web: Getting profile image for user: $targetUserId with aggressive localStorage retrieval',
        );

        // Use aggressive localStorage retrieval with multiple fallbacks
        base64Image = await _getFromAggressiveLocalStorage(userSpecificKey);

        if (base64Image == null || base64Image.isEmpty) {
          debugPrint(
            'Web: Aggressive localStorage empty, trying direct methods',
          );

          // Try direct localStorage access
          base64Image = html.window.localStorage[userSpecificKey];
          if (base64Image != null && base64Image.isNotEmpty) {
            debugPrint(
              'Web: Found in direct localStorage: $userSpecificKey (${base64Image.length} chars)',
            );
          }
        }

        if (base64Image == null || base64Image.isEmpty) {
          debugPrint(
            'No profile image found in any storage for user: $targetUserId',
          );
          return null;
        }

        final imageBytes = base64Decode(base64Image);

        // Update cache (only for current user)
        if (userId == null) {
          _cachedProfileImage = base64Image;
          _cachedUserId = targetUserId;
        }

        debugPrint(
          'Profile image loaded successfully (${imageBytes.length} bytes) for user: $targetUserId',
        );
        return imageBytes;
      } else {
        // For mobile platforms, use SharedPreferences
        debugPrint(
          'Mobile: Profile image retrieval requires SharedPreferences implementation',
        );
        return null;
      }
    } catch (e) {
      debugPrint('Error getting profile image from local storage: $e');
      return null;
    }
  }

  // Remove profile image from local storage
  static Future<bool> removeProfileImage() async {
    try {
      final userSpecificKey = _getUserSpecificKey(_profileImageKey);

      if (kIsWeb) {
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser != null) {
          // Remove all possible keys
          final keys = [
            userSpecificKey,
            'backup_$userSpecificKey',
            'persistent_$userSpecificKey',
            'starstream_$userSpecificKey',
            'user_$userSpecificKey',
            'profile_$userSpecificKey',
            'img_$userSpecificKey',
            'data_$userSpecificKey',
            'encoded_profile_${currentUser.uid}',
            'session_profile_${currentUser.uid}',
          ];

          for (final key in keys) {
            html.window.localStorage.remove(key);
          }

          // Also remove from sessionStorage
          final sessionKey = 'session_profile_${currentUser.uid}';
          html.window.sessionStorage.remove(sessionKey);

          debugPrint('Web: Profile image removed from all storage locations');
        }
      } else {
        // Use SharedPreferences for mobile
        debugPrint('Mobile: Profile image removal not implemented');
      }

      // Clear cache to force refresh
      clearCache();

      return true;
    } catch (e) {
      debugPrint('Error removing profile image: $e');
      return false;
    }
  }

  // Clear cache
  static void clearCache() {
    _cachedProfileImage = null;
    _cachedUserId = null;
  }

  // Debug localStorage contents
  static void debugLocalStorage() {
    if (!kIsWeb) return;

    debugPrint('=== LocalStorage Debug ===');
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final userSpecificKey = _getUserSpecificKey(_profileImageKey);
      debugPrint(
        'Generated user-specific key: $userSpecificKey for user: ${user.uid}',
      );
      debugPrint('Key: $userSpecificKey');
      debugPrint(
        'Has value: ${html.window.localStorage[userSpecificKey] != null}',
      );
      debugPrint(
        'Value length: ${html.window.localStorage[userSpecificKey]?.length ?? 0}',
      );

      debugPrint('Checking profile image key directly...');
      final profileKey = 'profile_image_${user.uid}';
      debugPrint('Direct key: $profileKey');
      debugPrint(
        'Direct has value: ${html.window.localStorage[profileKey] != null}',
      );
      debugPrint(
        'Direct value length: ${html.window.localStorage[profileKey]?.length ?? 0}',
      );
    }
    debugPrint('=== End Debug ===');
  }
}
