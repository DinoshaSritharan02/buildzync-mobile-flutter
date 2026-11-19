import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

/// Standard surface card widget with BuildZync styling tokens.
class BzCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Border? border;

  const BzCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTokens.space16),
    this.onTap,
    this.backgroundColor,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? AppTokens.surfaceWhite,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: border ?? Border.all(color: AppTokens.borderLight, width: 1),
        boxShadow: AppTokens.shadowSm,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}
