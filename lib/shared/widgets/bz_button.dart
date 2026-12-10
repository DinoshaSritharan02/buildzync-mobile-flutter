import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

enum BzButtonVariant {
  primary,
  secondary,
  outline,
  danger,
}

/// Standard customizable button conforming to BuildZync Design Tokens.
class BzButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final BzButtonVariant variant;
  final bool isLoading;
  final IconData? icon;
  final double? width;
  final double height;

  const BzButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = BzButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.width,
    this.height = 50.0,
  });

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null && !isLoading;

    Color backgroundColor;
    Color foregroundColor;
    BorderSide? borderSide;

    switch (variant) {
      case BzButtonVariant.primary:
        backgroundColor = AppTokens.navyPrimary;
        foregroundColor = AppTokens.textOnNavy;
        break;
      case BzButtonVariant.secondary:
        backgroundColor = AppTokens.emerald;
        foregroundColor = Colors.white;
        break;
      case BzButtonVariant.outline:
        backgroundColor = Colors.transparent;
        foregroundColor = AppTokens.navyPrimary;
        borderSide = const BorderSide(color: AppTokens.borderMedium, width: 1.5);
        break;
      case BzButtonVariant.danger:
        backgroundColor = AppTokens.dangerRed;
        foregroundColor = Colors.white;
        break;
    }

    final child = isLoading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(foregroundColor),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: foregroundColor),
                const SizedBox(width: AppTokens.space8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontFamilyFallback: AppTypography.fontFamilyFallback,
                    color: foregroundColor,
                    fontSize: AppTokens.fontSizeButton,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          );

    return SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: Material(
        color: isEnabled ? backgroundColor : AppTokens.borderLight,
        borderRadius: BorderRadius.circular(AppTokens.innerRadius),
        child: InkWell(
          onTap: isEnabled ? onPressed : null,
          borderRadius: BorderRadius.circular(AppTokens.innerRadius),
          child: Container(
            decoration: BoxDecoration(
              border: borderSide != null ? Border.fromBorderSide(borderSide) : null,
              borderRadius: BorderRadius.circular(AppTokens.innerRadius),
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: AppTokens.space16),
            child: child,
          ),
        ),
      ),
    );
  }
}
