import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreImageService {
  static Future<String> uploadImageAsBase64(XFile imageFile) async {
    try {
      debugPrint('=== FIRESTORE BASE64 UPLOAD START ===');
      debugPrint('File name: ${imageFile.name}');
      debugPrint('File size: ${await imageFile.length()} bytes');

      // Read file bytes
      Uint8List imageBytes;
      if (kIsWeb) {
        imageBytes = await imageFile.readAsBytes();
      } else {
        imageBytes = await imageFile.readAsBytes();
      }

      // Check Firestore size limit (1MB per document)
      if (imageBytes.length > 1024 * 1024) {
        debugPrint('ERROR: File too large for Firestore (max 1MB)');
        throw Exception(
          'Image too large for Firestore database. Maximum size is 1MB per document.',
        );
      }

      // Convert to base64
      String base64String = base64Encode(imageBytes);
      debugPrint('Base64 length: ${base64String.length} characters');
      debugPrint(
        'Base64 size: ${(base64String.length / 1024).toStringAsFixed(1)} KB',
      );

      // Create data URL
      String dataUrl = 'data:image/jpeg;base64,$base64String';
      debugPrint('Data URL created successfully');
      debugPrint('=== FIRESTORE BASE64 UPLOAD COMPLETE ===');

      return dataUrl;
    } catch (e) {
      debugPrint('ERROR in base64 conversion: $e');
      throw Exception('Failed to convert image to base64: $e');
    }
  }

  static Future<String> createPostWithImage({
    required String userId,
    required String caption,
    required String dataUrl,
    String mediaType = 'image',
    String challengeId = '',
  }) async {
    try {
      debugPrint('=== CREATING FIRESTORE POST ===');

      // Create post document with base64 image
      Map<String, dynamic> postData = {
        'userId': userId,
        'caption': caption,
        'mediaUrl': dataUrl, // Store base64 data URL
        'mediaType': mediaType,
        'likeCount': 0,
        'saveCount': 0,
        'challengeId': challengeId,
        'tags': [],
        'createdAt': Timestamp.now(),
        'isBase64': true, // Flag to identify base64 posts
      };

      DocumentReference docRef = await FirebaseFirestore.instance
          .collection('posts')
          .add(postData);

      debugPrint('Post created with ID: ${docRef.id}');
      debugPrint('=== FIRESTORE POST COMPLETE ===');

      return docRef.id;
    } catch (e) {
      debugPrint('ERROR creating Firestore post: $e');
      throw Exception('Failed to create post: $e');
    }
  }
}
