import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/local_image_service.dart';

class AdaptiveImageWidget extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;

  const AdaptiveImageWidget({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
  });

  bool get isLocalStorage => imageUrl.startsWith('local://');
  String get localImageId => imageUrl.replaceFirst('local://', '');

  @override
  Widget build(BuildContext context) {
    if (isLocalStorage) {
      // Handle local storage image for specific user
      return FutureBuilder<Widget>(
        future:
            LocalImageService.getProfileImageForUser(
              localImageId.isEmpty ? null : localImageId,
            ).then((imageBytes) {
              if (imageBytes != null) {
                return Image.memory(
                  imageBytes,
                  width: width,
                  height: height,
                  fit: fit,
                );
              }
              return errorWidget ?? _buildDefaultErrorWidget();
            }),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return placeholder ?? _buildDefaultPlaceholder();
          }

          if (snapshot.hasData && snapshot.data != null) {
            return snapshot.data as Widget;
          }

          return errorWidget ?? _buildDefaultErrorWidget();
        },
      );
    } else {
      // Handle network image (Firebase)
      return CachedNetworkImage(
        imageUrl: imageUrl,
        width: width,
        height: height,
        fit: fit,
        placeholder: (context, url) =>
            placeholder ?? _buildDefaultPlaceholder(),
        errorWidget: (context, url, error) =>
            errorWidget ?? _buildDefaultErrorWidget(),
      );
    }
  }

  Widget _buildDefaultPlaceholder() {
    return Container(
      width: width,
      height: height,
      color: Colors.grey[300],
      child: const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.grey),
        ),
      ),
    );
  }

  Widget _buildDefaultErrorWidget() {
    return Container(
      width: width,
      height: height,
      color: Colors.grey[300],
      child: const Icon(Icons.broken_image, color: Colors.grey, size: 48),
    );
  }
}
