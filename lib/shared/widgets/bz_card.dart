import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

/// Standard surface card widget with BuildZync styling tokens.
class BzCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Border? border;
  final double borderRadius;

  const BzCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTokens.space16),
    this.onTap,
    this.backgroundColor,
    this.border,
    this.borderRadius = AppTokens.cardRadius,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? AppTokens.surfaceWhite,
        borderRadius: radius,
        border: border ?? Border.all(color: AppTokens.borderLight, width: 1),
        boxShadow: AppTokens.shadowCard,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}
