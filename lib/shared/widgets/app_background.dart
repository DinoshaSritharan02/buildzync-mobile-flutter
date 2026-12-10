import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Architectural Blueprint Body Background Wrapper:
/// Integrates the architectural blueprint & construction drawing as the body background
/// with subtle watermark opacity and solid color base for readability.
class AppBackground extends StatelessWidget {
  final Widget child;
  final bool showBlueprint;
  final double blueprintOpacity;

  const AppBackground({
    super.key,
    required this.child,
    this.showBlueprint = true,
    this.blueprintOpacity = 0.08,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Solid light background
        Container(color: AppColors.background),
        // Subtle architectural blueprint watermark (uses Image opacity directly to avoid saveLayer)
        if (showBlueprint)
          Positioned.fill(
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/blueprint_bg.jpg',
                opacity: AlwaysStoppedAnimation<double>(
                  blueprintOpacity.clamp(0.0, 1.0),
                ),
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                cacheWidth: 720,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
          ),
        child,
      ],
    );
  }
}
