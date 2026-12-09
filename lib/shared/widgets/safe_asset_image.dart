import 'package:flutter/material.dart';
import 'dart:typed_data';
import '../../core/constants/api_endpoints.dart';
import '../theme/app_colors.dart';
import '../utils/image_cache_helper.dart';

/// Safe asset image widget with bounded sizing and graceful fallback placeholder.
class SafeAssetImage extends StatelessWidget {
  final String? assetPath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final double borderRadius;
  final IconData fallbackIcon;
  final Color fallbackColor;

  const SafeAssetImage({
    super.key,
    required this.assetPath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.borderRadius = 0,
    this.fallbackIcon = Icons.apartment_rounded,
    this.fallbackColor = AppColors.primary,
  });

  Widget _buildFallback() {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFFF1F5F9),
      alignment: Alignment.center,
      child: Icon(
        fallbackIcon,
        color: fallbackColor.withValues(alpha: 0.65),
        size: (height != null && height! < 64) ? 24 : 32,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (assetPath == null || assetPath!.isEmpty) {
      return _buildFallback();
    }

    final cacheW = resolveImageCacheDimension(context, width);
    final cacheH = cacheW == null ? resolveImageCacheDimension(context, height) : null;

    final path = assetPath!.trim();
    if (path.startsWith('data:image/')) {
      try {
        final bytes = UriData.fromUri(Uri.parse(path)).contentAsBytes();
        return _clipIfNeeded(Image.memory(
          Uint8List.fromList(bytes),
          width: width,
          height: height,
          cacheWidth: cacheW,
          cacheHeight: cacheH,
          fit: fit,
          alignment: alignment,
          errorBuilder: (context, error, stackTrace) => _buildFallback(),
        ));
      } catch (_) {
        return _buildFallback();
      }
    }

    final resolvedUrl = path.startsWith('/v1/')
        ? '${ApiEndpoints.defaultBaseUrl}$path'
        : path;
    final imageWidget = resolvedUrl.startsWith('http')
        ? Image.network(
            resolvedUrl,
            width: width,
            height: height,
            cacheWidth: cacheW,
            cacheHeight: cacheH,
            fit: fit,
            alignment: alignment,
            errorBuilder: (context, error, stackTrace) => _buildFallback(),
          )
        : Image.asset(
            resolvedUrl,
            width: width,
            height: height,
            cacheWidth: cacheW,
            cacheHeight: cacheH,
            fit: fit,
            alignment: alignment,
            errorBuilder: (context, error, stackTrace) => _buildFallback(),
          );

    return _clipIfNeeded(imageWidget);
  }

  Widget _clipIfNeeded(Widget imageWidget) => borderRadius > 0
      ? ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: imageWidget,
        )
      : imageWidget;
}
