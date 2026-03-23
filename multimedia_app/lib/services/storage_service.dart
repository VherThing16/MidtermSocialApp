import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';
import 'dart:async';
import '../core/constants.dart';
import 'image_compression_service.dart';
import 'local_image_service.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  Future<String?> uploadProfileImage(String userId, XFile imageFile) async {
    try {
      Reference ref = _storage
          .ref()
          .child(AppConstants.profileImagesPath)
          .child(userId)
          .child('${DateTime.now().millisecondsSinceEpoch}.jpg');

      UploadTask uploadTask = ref.putFile(File(imageFile.path));
      TaskSnapshot snapshot = await uploadTask;

      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      throw Exception('Error uploading profile image: $e');
    }
  }

  Future<String?> uploadChallengeImage(XFile imageFile) async {
    try {
      // Try Firebase Storage first
      Reference ref = _storage
          .ref()
          .child('challenges')
          .child('${DateTime.now().millisecondsSinceEpoch}.jpg');

      UploadTask uploadTask = ref.putFile(File(imageFile.path));
      TaskSnapshot snapshot = await uploadTask;

      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      // Fallback to local storage if Firebase fails
      debugPrint('Firebase storage failed, using local storage: $e');
      try {
        String? localImageId = await LocalImageService.saveImageToLocal(
          imageFile,
        );
        if (localImageId != null) {
          // Return a special URL format to indicate local storage
          return 'local://$localImageId';
        }
      } catch (localError) {
        debugPrint('Local storage also failed: $localError');
      }
      throw Exception('Error uploading challenge image: $e');
    }
  }

  Future<String?> uploadPostImage(String postId, XFile imageFile) async {
    try {
      debugPrint('=== STORAGE UPLOAD START ===');
      debugPrint('Post ID: $postId');
      debugPrint('File name: ${imageFile.name}');
      debugPrint('File path: ${imageFile.path}');
      debugPrint('kIsWeb: $kIsWeb');

      // Test Firebase Storage connectivity first
      debugPrint('Testing Firebase Storage connectivity...');
      try {
        Reference testRef = _storage.ref().child(
          'test_connection_${DateTime.now().millisecondsSinceEpoch}.txt',
        );
        await testRef.putString('test');
        await testRef.delete();
        debugPrint('Firebase Storage connectivity: OK');
      } catch (e) {
        debugPrint('Firebase Storage connectivity FAILED: $e');
        throw Exception(
          'Firebase Storage is not accessible. Please check your Firebase configuration and internet connection.',
        );
      }

      Reference ref = _storage
          .ref()
          .child(AppConstants.postImagesPath)
          .child(postId)
          .child('${DateTime.now().millisecondsSinceEpoch}.jpg');

      debugPrint('Storage reference created: ${ref.fullPath}');

      Uint8List fileBytes;

      if (kIsWeb) {
        // On web, compress and use bytes directly
        debugPrint('Compressing image for web...');
        fileBytes = await ImageCompressionService.compressImage(
          imageFile,
          maxWidth: 1024, // Back to 1024 for better quality
          maxHeight: 1024, // Back to 1024 for better quality
          quality: 85, // Back to 85 for better quality
          maxFileSizeBytes:
              7 * 1024 * 1024, // 7MB target (increased for reliability)
        );
        debugPrint(
          'Compressed file bytes ready, size: ${fileBytes.length} bytes',
        );
      } else {
        // On mobile/desktop, compress and use file path
        debugPrint('Compressing image for mobile/desktop...');
        XFile compressedFile =
            await ImageCompressionService.compressImageToXFile(
              imageFile,
              maxWidth: 1024, // Back to 1024 for better quality
              maxHeight: 1024, // Back to 1024 for better quality
              quality: 85, // Back to 85 for better quality
            );
        fileBytes = await File(compressedFile.path).readAsBytes();
        debugPrint('Compressed file ready, size: ${fileBytes.length} bytes');
      }

      int maxRetries = 3;
      String? downloadUrl;

      // For small files (< 100KB), try direct upload without compression
      if (fileBytes.length < 100 * 1024) {
        debugPrint(
          'Small file detected (${fileBytes.length} bytes), trying direct upload...',
        );
        try {
          UploadTask directTask = ref.putData(fileBytes);
          TaskSnapshot directSnapshot = await directTask.timeout(
            Duration(minutes: 2),
            onTimeout: () {
              debugPrint('Direct upload timed out');
              throw TimeoutException(
                'Direct upload timed out',
                Duration(minutes: 2),
              );
            },
          );

          if (directSnapshot.state == TaskState.success) {
            downloadUrl = await directSnapshot.ref.getDownloadURL();
            debugPrint('Direct upload successful! URL: $downloadUrl');
            debugPrint('=== STORAGE UPLOAD COMPLETE (DIRECT) ===');
            return downloadUrl;
          } else {
            debugPrint('Direct upload failed, falling back to retry method...');
          }
        } catch (e) {
          debugPrint(
            'Direct upload failed: $e, falling back to retry method...',
          );
        }
      }

      debugPrint('Starting upload task...');

      // Retry logic with exponential backoff
      for (int attempt = 1; attempt <= maxRetries; attempt++) {
        try {
          debugPrint('=== UPLOAD ATTEMPT $attempt of $maxRetries ===');
          debugPrint('File size: ${fileBytes.length} bytes');
          debugPrint('Storage path: ${ref.fullPath}');

          UploadTask uploadTask = ref.putData(fileBytes);

          debugPrint('UploadTask created, waiting for completion...');

          // Add upload progress monitoring
          uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
            debugPrint(
              'Progress: ${snapshot.bytesTransferred}/${snapshot.totalBytes} (${((snapshot.bytesTransferred / snapshot.totalBytes) * 100).toStringAsFixed(1)}%) | State: ${snapshot.state}',
            );

            if (snapshot.state == TaskState.error) {
              debugPrint('ERROR: Upload task state is error');
            }
          });

          // Add timeout to prevent hanging - increased to 7 minutes
          debugPrint('Starting upload with 7 minute timeout...');
          TaskSnapshot snapshot = await uploadTask.timeout(
            Duration(minutes: 7),
            onTimeout: () {
              debugPrint('TIMEOUT: Upload timed out after 7 minutes');
              throw TimeoutException(
                'Image upload timed out after 7 minutes. Please check your internet connection and try again.',
                Duration(minutes: 7),
              );
            },
          );

          debugPrint('Upload completed! State: ${snapshot.state}');
          if (snapshot.state == TaskState.error) {
            debugPrint('ERROR: Final snapshot state is error');
            throw Exception('Upload failed with error state');
          }

          debugPrint('Upload successful! Bytes: ${snapshot.bytesTransferred}');

          downloadUrl = await snapshot.ref.getDownloadURL();
          debugPrint('Download URL obtained: $downloadUrl');

          // If we got here, upload was successful
          debugPrint('=== UPLOAD SUCCESSFUL ===');
          break;
        } catch (e) {
          debugPrint('Upload attempt $attempt failed: $e');

          if (attempt == maxRetries) {
            // Last attempt failed, rethrow the exception
            rethrow;
          }

          // Wait before retry (exponential backoff: 2s, 4s, 8s)
          int waitTime = 2 * attempt;
          debugPrint('Waiting $waitTime seconds before retry...');
          await Future.delayed(Duration(seconds: waitTime));
        }
      }

      if (downloadUrl == null) {
        throw Exception('All upload attempts failed');
      }

      debugPrint('=== STORAGE UPLOAD COMPLETE ===');

      return downloadUrl;
    } catch (e) {
      debugPrint('ERROR in uploadPostImage: $e');
      throw Exception('Error uploading post image: $e');
    }
  }

  Future<String?> uploadPostVideo(String postId, XFile videoFile) async {
    try {
      debugPrint('uploadPostVideo called for postId: $postId');
      debugPrint('kIsWeb: $kIsWeb');
      debugPrint('videoFile path: ${videoFile.path}');
      debugPrint('videoFile name: ${videoFile.name}');

      Reference ref = _storage
          .ref()
          .child(AppConstants.postVideosPath)
          .child(postId)
          .child('${DateTime.now().millisecondsSinceEpoch}.mp4');

      UploadTask uploadTask;

      if (kIsWeb) {
        // On web, use bytes directly
        debugPrint('Reading video file bytes for web...');
        Uint8List fileBytes = await videoFile.readAsBytes();
        debugPrint('File bytes read, size: ${fileBytes.length} bytes');
        uploadTask = ref.putData(fileBytes);
      } else {
        // On mobile/desktop, use file path
        debugPrint('Uploading video from file path for mobile/desktop.');
        uploadTask = ref.putFile(File(videoFile.path));
      }

      debugPrint('Starting video upload task...');
      TaskSnapshot snapshot = await uploadTask;
      debugPrint('Video upload completed, snapshot state: ${snapshot.state}');

      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      throw Exception('Error uploading post video: $e');
    }
  }

  Future<String?> uploadChatImage(String chatId, XFile imageFile) async {
    try {
      Reference ref = _storage
          .ref()
          .child(AppConstants.chatImagesPath)
          .child(chatId)
          .child('${DateTime.now().millisecondsSinceEpoch}.jpg');

      UploadTask uploadTask;

      if (kIsWeb) {
        // On web, read file as bytes and upload
        Uint8List fileBytes = await imageFile.readAsBytes();
        uploadTask = ref.putData(fileBytes);
      } else {
        // On mobile/desktop, use file path
        uploadTask = ref.putFile(File(imageFile.path));
      }

      TaskSnapshot snapshot = await uploadTask;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      throw Exception('Error uploading chat image: $e');
    }
  }

  Future<XFile?> pickImage() async {
    try {
      // On web, use image_picker with better error handling
      if (kIsWeb) {
        try {
          XFile? pickedFile = await _picker.pickImage(
            source: ImageSource.gallery,
          );

          if (pickedFile != null) {
            // Validate the file on web
            int fileSize = await pickedFile.length();
            if (fileSize > 50 * 1024 * 1024) {
              // 50MB limit
              throw Exception(
                'File too large. Please select an image under 50MB.',
              );
            }
            return pickedFile;
          }
          return null;
        } catch (e) {
          throw Exception('Failed to pick image: $e');
        }
      } else {
        // On mobile/desktop, use image_picker directly
        return await _picker.pickImage(source: ImageSource.gallery);
      }
    } catch (e) {
      throw Exception('Failed to pick image: $e');
    }
  }

  Future<String?> uploadPhoto(String photoId, XFile imageFile) async {
    try {
      Reference ref = _storage
          .ref()
          .child(AppConstants.postImagesPath)
          .child('photos')
          .child(photoId)
          .child('${DateTime.now().millisecondsSinceEpoch}.jpg');

      UploadTask uploadTask;

      if (kIsWeb) {
        // On web, use bytes directly
        Uint8List fileBytes = await imageFile.readAsBytes();
        uploadTask = ref.putData(fileBytes);
      } else {
        // On mobile/desktop, use file path
        uploadTask = ref.putFile(File(imageFile.path));
      }

      TaskSnapshot snapshot = await uploadTask;

      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      throw Exception('Error uploading photo: $e');
    }
  }

  Future<XFile?> pickMedia() async {
    try {
      // Use file_picker for images only
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result != null) {
        XFile file;

        if (kIsWeb) {
          if (result.files.single.bytes == null) {
            throw Exception('File bytes not available on web.');
          }
          file = XFile.fromData(
            result.files.single.bytes!,
            name: result.files.single.name,
          );
        } else {
          if (result.files.single.path == null) {
            throw Exception('File path not available on this platform.');
          }
          file = XFile(result.files.single.path!);
        }

        // Validate image constraints
        int fileSize = await file.length();
        if (fileSize > 10 * 1024 * 1024) {
          throw Exception(
            'Image file too large. Please select an image under 10MB.',
          );
        }

        return file;
      }

      return null;
    } catch (e) {
      throw Exception('Error picking media: $e');
    }
  }

  Future<void> deleteFile(String fileUrl) async {
    try {
      Reference ref = _storage.refFromURL(fileUrl);
      await ref.delete();
    } catch (e) {
      throw Exception('Error deleting file: $e');
    }
  }
}
