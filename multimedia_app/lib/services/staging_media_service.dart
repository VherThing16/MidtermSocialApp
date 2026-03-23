import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class StagingMediaService {
  static final FirebaseStorage _storage = FirebaseStorage.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Upload large file to staging area first
  static Future<String?> uploadToStaging(
    XFile file, {
    String? customId,
    String? userId,
  }) async {
    try {
      String fileId =
          customId ?? 'staging_${DateTime.now().millisecondsSinceEpoch}';
      String fileExtension = file.name.split('.').last.toLowerCase();

      // Determine content type
      String contentType = _getContentType(fileExtension);

      // Create reference in staging bucket
      Reference ref = _storage.ref().child('staging/$fileId.$fileExtension');

      // Set metadata
      Map<String, String> customMetadata = {
        'originalName': file.name,
        'uploadedAt': Timestamp.now().millisecondsSinceEpoch.toString(),
        'fileSize': (await file.length()).toString(),
        'uploadedBy': userId ?? 'anonymous',
      };

      final SettableMetadata metadataObj = SettableMetadata(
        contentType: contentType,
        customMetadata: customMetadata,
      );

      UploadTask uploadTask;

      if (kIsWeb) {
        // Handle web files
        Uint8List bytes = await file.readAsBytes();
        uploadTask = ref.putData(bytes, metadataObj);
      } else {
        // Handle mobile files
        uploadTask = ref.putFile(File(file.path), metadataObj);
      }

      // Wait for upload completion
      TaskSnapshot snapshot = await uploadTask;
      String downloadUrl = await snapshot.ref.getDownloadURL();

      // Save staging info to Firestore
      await _saveStagingInfo(fileId, {
        'downloadUrl': downloadUrl,
        'originalName': file.name,
        'contentType': contentType,
        'fileSize': await file.length(),
        'uploadedAt': Timestamp.now(),
        'status': 'processing',
        'uploadedBy': userId ?? 'anonymous',
      });

      return downloadUrl;
    } catch (e) {
      throw Exception('Failed to upload to staging: $e');
    }
  }

  /// Save staging information to Firestore
  static Future<void> _saveStagingInfo(
    String fileId,
    Map<String, dynamic> info,
  ) async {
    await _firestore.collection('media_staging').doc(fileId).set(info);
  }

  /// Get staging information
  static Future<DocumentSnapshot?> getStagingInfo(String fileId) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('media_staging')
          .doc(fileId)
          .get();
      return doc;
    } catch (e) {
      debugPrint('Error getting staging info: $e');
      return null;
    }
  }

  /// Update staging status
  static Future<void> updateStagingStatus(String fileId, String status) async {
    try {
      await _firestore.collection('media_staging').doc(fileId).update({
        'status': status,
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      debugPrint('Error updating staging status: $e');
    }
  }

  /// Move from staging to permanent storage
  static Future<String?> moveToPermanent(
    String fileId,
    String permanentPath, {
    String? newFileName,
  }) async {
    try {
      // Get staging info
      DocumentSnapshot? stagingDoc = await getStagingInfo(fileId);
      if (stagingDoc == null || !stagingDoc.exists) {
        throw Exception('Staging file not found');
      }

      Map<String, dynamic> stagingData =
          stagingDoc.data() as Map<String, dynamic>;
      String stagingUrl = stagingData['downloadUrl'];

      // Get file reference from staging URL
      Reference stagingRef = _storage.refFromURL(stagingUrl);

      // Create permanent reference
      String fileName = newFileName ?? stagingData['originalName'];
      Reference permanentRef = _storage.ref().child('$permanentPath/$fileName');

      // For web, we need to download and re-upload
      if (kIsWeb) {
        Uint8List? fileData = await stagingRef.getData();
        if (fileData != null) {
          await permanentRef.putData(fileData);
        } else {
          throw Exception('Failed to retrieve file data from staging');
        }
      } else {
        // For mobile, we can use the file directly
        // This is a simplified approach - in production you'd want proper file copying
        Uint8List? fileData = await stagingRef.getData();
        if (fileData != null) {
          await permanentRef.putData(fileData);
        } else {
          throw Exception('Failed to retrieve file data from staging');
        }
      }

      // Get permanent download URL
      String permanentUrl = await permanentRef.getDownloadURL();

      // Update staging status
      await updateStagingStatus(fileId, 'moved');

      return permanentUrl;
    } catch (e) {
      throw Exception('Failed to move to permanent storage: $e');
    }
  }

  /// Clean up staging files
  static Future<void> cleanupStaging(String fileId) async {
    try {
      // Get staging info
      DocumentSnapshot? stagingDoc = await getStagingInfo(fileId);
      if (stagingDoc == null || !stagingDoc.exists) return;

      Map<String, dynamic> stagingData =
          stagingDoc.data() as Map<String, dynamic>;
      String stagingUrl = stagingData['downloadUrl'];

      // Delete from storage
      Reference ref = _storage.refFromURL(stagingUrl);
      await ref.delete();

      // Mark as cleaned up in Firestore
      await updateStagingStatus(fileId, 'cleaned');
    } catch (e) {
      debugPrint('Error cleaning up staging: $e');
    }
  }

  /// Get content type based on file extension
  static String _getContentType(String extension) {
    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'avi':
        return 'video/x-msvideo';
      case 'mkv':
        return 'video/x-matroska';
      case 'webm':
        return 'video/webm';
      default:
        return 'application/octet-stream';
    }
  }

  /// Get all staging files for a user
  static Future<QuerySnapshot> getUserStagingFiles(String userId) async {
    return await _firestore
        .collection('media_staging')
        .where('uploadedBy', isEqualTo: userId)
        .orderBy('uploadedAt', descending: true)
        .get();
  }

  /// Delete staging file completely
  static Future<void> deleteStagingFile(String fileId) async {
    try {
      DocumentSnapshot? stagingDoc = await getStagingInfo(fileId);
      if (stagingDoc != null && stagingDoc.exists) {
        Map<String, dynamic> stagingData =
            stagingDoc.data() as Map<String, dynamic>;
        String stagingUrl = stagingData['downloadUrl'];

        // Delete from storage
        Reference ref = _storage.refFromURL(stagingUrl);
        await ref.delete();

        // Delete from Firestore
        await _firestore.collection('media_staging').doc(fileId).delete();
      }
    } catch (e) {
      debugPrint('Error deleting staging file: $e');
    }
  }
}
