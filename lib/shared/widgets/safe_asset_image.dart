import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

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

    final imageWidget = assetPath!.startsWith('http')
        ? Image.network(
            assetPath!,
            width: width,
            height: height,
            fit: fit,
            alignment: alignment,
            errorBuilder: (context, error, stackTrace) => _buildFallback(),
          )
        : Image.asset(
            assetPath!,
            width: width,
            height: height,
            fit: fit,
            alignment: alignment,
            errorBuilder: (context, error, stackTrace) => _buildFallback(),
          );

    if (borderRadius > 0) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: imageWidget,
      );
    }

    return imageWidget;
  }
}
