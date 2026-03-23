import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:typed_data';
import 'dart:async';
import 'package:image/image.dart' as img;
import '../../services/local_image_service.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key, required this.onImageCaptured});

  final void Function(Uint8List)? onImageCaptured;

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isCameraInitialized = false;
  bool _isTakingPicture = false;
  int _selectedCameraIndex = 0;
  FlashMode _flashMode = FlashMode.auto;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  @override
  void dispose() {
    // Dispose camera controller properly
    _controller?.dispose();
    _controller = null;
    super.dispose();
  }

  Future<void> _initializeCamera() async {
    try {
      // Request camera permission first
      final cameraPermission = await Permission.camera.request();
      if (!cameraPermission.isGranted) {
        if (mounted) {
          _showErrorSnackBar('Camera permission is required to take photos');
          Navigator.pop(context);
        }
        return;
      }

      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) {
        // Prefer front camera for selfies, fallback to back camera
        _selectedCameraIndex = _cameras.indexWhere(
          (camera) => camera.lensDirection == CameraLensDirection.front,
        );
        if (_selectedCameraIndex == -1) {
          _selectedCameraIndex = 0;
        }

        await _initializeCameraController();
      } else {
        _showErrorSnackBar('No cameras available on this device');
      }
    } catch (e) {
      debugPrint('Error initializing camera: $e');
      _showErrorSnackBar('Failed to initialize camera: $e');
    }
  }

  Future<void> _initializeCameraController() async {
    if (_cameras.isEmpty) return;

    int retryCount = 0;
    const maxRetries = 3;

    while (retryCount < maxRetries) {
      try {
        _controller = CameraController(
          _cameras[_selectedCameraIndex],
          ResolutionPreset.high,
          enableAudio: false,
          imageFormatGroup: ImageFormatGroup.jpeg,
        );

        await _controller!.initialize().timeout(
          const Duration(seconds: 15),
          onTimeout: () {
            throw TimeoutException('Camera initialization timeout');
          },
        );

        if (mounted) {
          setState(() {
            _isCameraInitialized = true;
          });
        }
        return; // Success, exit retry loop
      } catch (e) {
        debugPrint(
          'Camera initialization attempt ${retryCount + 1} failed: $e',
        );
        retryCount++;

        if (retryCount >= maxRetries) {
          if (mounted) {
            _showErrorSnackBar(
              'Failed to initialize camera after $maxRetries attempts',
            );
            // Try to initialize with different camera if available
            if (_cameras.length > 1) {
              _selectedCameraIndex =
                  (_selectedCameraIndex + 1) % _cameras.length;
              retryCount = 0; // Reset retry count for new camera
            } else {
              return; // No more cameras to try
            }
          }
        } else {
          // Wait before retry
          await Future.delayed(const Duration(milliseconds: 500));
        }
      }
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) {
      _showErrorSnackBar('No other cameras available');
      return;
    }

    setState(() {
      _isCameraInitialized = false;
    });

    // Dispose current controller before switching
    await _controller?.dispose();
    _controller = null;

    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    await _initializeCameraController();
  }

  Future<void> _toggleFlash() async {
    if (_controller == null || !_controller!.value.isInitialized) return;

    FlashMode newFlashMode;
    switch (_flashMode) {
      case FlashMode.auto:
        newFlashMode = FlashMode.off;
        break;
      case FlashMode.off:
        newFlashMode = FlashMode.always;
        break;
      case FlashMode.always:
        newFlashMode = FlashMode.auto;
        break;
      case FlashMode.torch:
        newFlashMode = FlashMode.auto;
        break;
    }

    try {
      await _controller!.setFlashMode(newFlashMode);
      if (mounted) {
        setState(() {
          _flashMode = newFlashMode;
        });
      }
    } catch (e) {
      debugPrint('Error toggling flash: $e');
      if (mounted) {
        _showErrorSnackBar('Flash not available on this device');
      }
    }
  }

  Future<void> _takePicture() async {
    if (_controller == null ||
        !_controller!.value.isInitialized ||
        _isTakingPicture) {
      return;
    }

    setState(() {
      _isTakingPicture = true;
    });

    try {
      // Add timeout for taking picture
      final XFile picture = await _controller!.takePicture().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('Failed to take picture within 10 seconds');
        },
      );

      if (mounted) {
        // Process the captured image
        await _processCapturedImage(picture);
      }
    } catch (e) {
      debugPrint('Error taking picture: $e');
      if (mounted) {
        String errorMessage = 'Failed to take picture';
        if (e is TimeoutException) {
          errorMessage = 'Camera timeout. Please try again.';
        } else if (e.toString().contains('camera')) {
          errorMessage = 'Camera error. Please restart the camera.';
        }
        _showErrorSnackBar(errorMessage);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isTakingPicture = false;
        });
      }
    }
  }

  Future<void> _processCapturedImage(XFile picture) async {
    try {
      debugPrint('Image captured: ${picture.path}');

      // Add timeout for reading bytes
      final Uint8List originalBytes = await picture.readAsBytes().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('Failed to read image file within 10 seconds');
        },
      );

      debugPrint('Original file size: ${originalBytes.length} bytes');

      // Validate file size
      if (originalBytes.length < 100) {
        throw Exception('File too small or corrupted');
      }

      if (originalBytes.length > 20 * 1024 * 1024) {
        throw Exception('File too large. Please try again.');
      }

      // Compress image
      final Uint8List compressedBytes = await _compressImage(
        originalBytes,
        picture.path,
      );

      debugPrint('Compressed file size: ${compressedBytes.length} bytes');

      // Upload to local database
      bool success = await LocalImageService.uploadProfilePhotoToDatabase(
        compressedBytes,
      );
      debugPrint(
        'Camera screen: LocalImageService.uploadProfilePhotoToDatabase returned: $success',
      );

      if (!success) {
        _showErrorSnackBar('Failed to upload profile photo to local database');
        return;
      }

      // Navigate back with success
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      debugPrint('Error processing captured image: $e');
      _showErrorSnackBar('Error processing image: $e');
    }
  }

  Future<Uint8List> _compressImage(
    Uint8List imageBytes,
    String fileName,
  ) async {
    try {
      // Decode image
      img.Image? image = img.decodeImage(imageBytes);
      if (image == null) {
        throw Exception('Could not decode image');
      }

      // Resize if too large (max 1080px width/height)
      int maxSize = 1080;
      if (image.width > maxSize || image.height > maxSize) {
        image = img.copyResize(
          image,
          width: image.width > maxSize ? maxSize : null,
          height: image.height > maxSize ? maxSize : null,
        );
      }

      // Compress to JPEG with 75% quality
      final compressedBytes = img.encodeJpg(image, quality: 75);

      debugPrint(
        'Image compressed: ${imageBytes.length} → ${compressedBytes.length} bytes',
      );

      // Ensure final size is under 5MB
      if (compressedBytes.length > 5 * 1024 * 1024) {
        throw Exception(
          'Compressed image is still too large. Please try again.',
        );
      }

      return compressedBytes;
    } catch (e) {
      debugPrint('Error compressing image: $e');
      // If compression fails, return original
      if (imageBytes.length > 5 * 1024 * 1024) {
        throw Exception('Image is too large. Please try again.');
      }
      return imageBytes;
    }
  }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }

  IconData _getFlashIcon() {
    switch (_flashMode) {
      case FlashMode.auto:
        return Icons.flash_auto;
      case FlashMode.always:
        return Icons.flash_on;
      case FlashMode.off:
        return Icons.flash_off;
      case FlashMode.torch:
        return Icons.flash_on;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera preview
          if (_isCameraInitialized &&
              _controller != null &&
              _controller!.value.isInitialized)
            Positioned.fill(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _controller!.value.previewSize?.height ?? 720,
                  height: _controller!.value.previewSize?.width ?? 1280,
                  child: CameraPreview(_controller!),
                ),
              ),
            )
          else
            const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Initializing camera...',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),

          // Top controls
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Back button
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white, size: 28),
                ),

                // Flash and camera switch controls
                Row(
                  children: [
                    // Flash toggle
                    if (_cameras.isNotEmpty && _controller != null)
                      IconButton(
                        onPressed: _toggleFlash,
                        icon: Icon(
                          _getFlashIcon(),
                          color: Colors.white,
                          size: 28,
                        ),
                      ),

                    const SizedBox(width: 8),

                    // Camera switch
                    if (_cameras.length > 1)
                      IconButton(
                        onPressed: _switchCamera,
                        icon: const Icon(
                          Icons.flip_camera_ios,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Bottom controls
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 32,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Capture button
                GestureDetector(
                  onTap: _isTakingPicture ? null : _takePicture,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                      color: Colors.transparent,
                    ),
                    child: Center(
                      child: Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isTakingPicture ? Colors.grey : Colors.white,
                        ),
                        child: _isTakingPicture
                            ? const CircularProgressIndicator(
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.black,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
                ),

                // Empty space for symmetry
                const SizedBox(width: 64),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
