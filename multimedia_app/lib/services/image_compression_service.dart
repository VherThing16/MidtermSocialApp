import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'dart:io';

class ImageCompressionService {
  static Future<Uint8List> compressImage(
    XFile imageFile, {
    int maxWidth = 1024,
    int maxHeight = 1024,
    int quality = 85,
    int maxFileSizeBytes =
        7 * 1024 * 1024, // 7MB target (increased for reliability)
  }) async {
    try {
      debugPrint('=== IMAGE COMPRESSION START ===');
      debugPrint('Original file: ${imageFile.name}');

      Uint8List originalBytes;

      if (kIsWeb) {
        originalBytes = await imageFile.readAsBytes();
      } else {
        originalBytes = await File(imageFile.path).readAsBytes();
      }

      debugPrint(
        'Original size: ${originalBytes.length} bytes (${(originalBytes.length / 1024).toStringAsFixed(1)} KB)',
      );

      // If file is already small enough, return original
      if (originalBytes.length <= maxFileSizeBytes) {
        debugPrint('File is already small enough, skipping compression');
        return originalBytes;
      }

      // Decode the image
      img.Image? originalImage = img.decodeImage(originalBytes);

      if (originalImage == null) {
        debugPrint('ERROR: Could not decode image');
        throw Exception('Could not decode image');
      }

      debugPrint(
        'Original dimensions: ${originalImage.width}x${originalImage.height}',
      );

      // Calculate new dimensions maintaining aspect ratio
      int newWidth = originalImage.width;
      int newHeight = originalImage.height;

      if (originalImage.width > maxWidth || originalImage.height > maxHeight) {
        double widthRatio = maxWidth / originalImage.width;
        double heightRatio = maxHeight / originalImage.height;
        double ratio = widthRatio < heightRatio ? widthRatio : heightRatio;

        newWidth = (originalImage.width * ratio).round();
        newHeight = (originalImage.height * ratio).round();
      }

      debugPrint('New dimensions: ${newWidth}x$newHeight');

      // Resize the image only if dimensions changed
      img.Image processedImage = originalImage;
      if (newWidth != originalImage.width ||
          newHeight != originalImage.height) {
        processedImage = img.copyResize(
          originalImage,
          width: newWidth,
          height: newHeight,
          interpolation: img.Interpolation.average,
        );
        debugPrint('Image resized');
      }

      // Try multiple quality levels to find the best compression
      Uint8List? bestCompressed;
      int bestQuality = quality;

      // Try different quality levels in descending order
      List<int> qualityLevels = [90, 85, 75, 65, 50];

      for (int q in qualityLevels) {
        Uint8List compressedBytes = Uint8List.fromList(
          img.encodeJpg(processedImage, quality: q),
        );

        debugPrint(
          'Quality $q: ${compressedBytes.length} bytes (${(compressedBytes.length / 1024).toStringAsFixed(1)} KB)',
        );

        // If this is the first compression or it's smaller than previous best
        if (bestCompressed == null ||
            compressedBytes.length < bestCompressed.length) {
          bestCompressed = compressedBytes;
          bestQuality = q;
        }

        // Stop if we found a good compression
        if (compressedBytes.length <= maxFileSizeBytes) {
          debugPrint('Target size achieved at quality $q');
          break;
        }
      }

      // If all attempts failed to reduce size, use the smallest result
      if (bestCompressed == null) {
        debugPrint('Compression failed, using original');
        return originalBytes;
      }

      debugPrint('Best compression at quality $bestQuality');
      debugPrint(
        'Compressed size: ${bestCompressed.length} bytes (${(bestCompressed.length / 1024).toStringAsFixed(1)} KB)',
      );

      // Only use compressed version if it's actually smaller
      if (bestCompressed.length >= originalBytes.length) {
        debugPrint('Compression didn\'t help, using original');
        return originalBytes;
      }

      debugPrint(
        'Compression ratio: ${((1 - bestCompressed.length / originalBytes.length) * 100).toStringAsFixed(1)}%',
      );
      debugPrint('=== IMAGE COMPRESSION COMPLETE ===');

      return bestCompressed;
    } catch (e) {
      debugPrint('ERROR during image compression: $e');
      // If compression fails, return original bytes
      if (kIsWeb) {
        return await imageFile.readAsBytes();
      } else {
        return await File(imageFile.path).readAsBytes();
      }
    }
  }

  static Future<XFile> compressImageToXFile(
    XFile imageFile, {
    int maxWidth = 1024,
    int maxHeight = 1024,
    int quality = 85,
  }) async {
    Uint8List compressedBytes = await compressImage(
      imageFile,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      quality: quality,
    );

    return XFile.fromData(
      compressedBytes,
      name: 'compressed_${imageFile.name}',
    );
  }
}
