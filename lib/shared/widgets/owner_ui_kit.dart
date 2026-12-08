import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Shared BuildZync Owner Authenticated Design System UI Kit.
/// Provides unified surface cards, architectural section headers, badges,
/// modal bottom sheets, dialog headers, empty/error states, and overflow-safe
/// key-value rows across all authenticated Project Owner screens without
/// altering excluded auth/welcome widgets.

class BzSurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderWidth;
  final double borderRadius;
  final List<BoxShadow>? boxShadow;

  const BzSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTokens.space16),
    this.margin,
    this.onTap,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth = 1.0,
    this.borderRadius = AppTokens.cardRadius,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppTokens.surfaceWhite,
        borderRadius: radius,
        border: Border.all(
          color: borderColor ?? AppTokens.borderLight,
          width: borderWidth,
        ),
        boxShadow: boxShadow ?? AppTokens.shadowCard,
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

class BzEyebrowLabel extends StatelessWidget {
  final String text;
  final Color color;

  const BzEyebrowLabel(
    this.text, {
    super.key,
    this.color = AppTokens.accentOrange,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontFamily: AppTypography.fontFamily,
        fontFamilyFallback: AppTypography.fontFamilyFallback,
        fontSize: AppTokens.fontSizeMicro,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.0,
        color: color,
      ),
    );
  }
}

class BzSectionHeader extends StatelessWidget {
  final String title;
  final String? eyebrow;
  final String? subtitle;
  final Widget? trailing;
  final IconData? icon;

  const BzSectionHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.trailing,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Container(
            padding: const EdgeInsets.all(AppTokens.space8),
            decoration: BoxDecoration(
              color: AppTokens.surfaceSecondary,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              border: Border.all(color: AppTokens.borderLight),
            ),
            child: Icon(icon, size: 18, color: AppTokens.navyPrimary),
          ),
          const SizedBox(width: AppTokens.space12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null) ...[
                BzEyebrowLabel(eyebrow!),
                const SizedBox(height: 2),
              ],
              Text(
                title,
                style: const TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontFamilyFallback: AppTypography.fontFamilyFallback,
                  fontSize: AppTokens.fontSizeCardTitle,
                  fontWeight: FontWeight.w800,
                  color: AppTokens.navyDark,
                  letterSpacing: -0.2,
                  height: 1.25,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontFamilyFallback: AppTypography.fontFamilyFallback,
                    fontSize: AppTokens.fontSizeCaption,
                    color: AppTokens.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppTokens.space8),
          trailing!,
        ],
      ],
    );
  }
}

class BzBadgePill extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final IconData? icon;

  const BzBadgePill({
    super.key,
    required this.label,
    this.backgroundColor = AppTokens.surfaceSecondary,
    this.foregroundColor = AppTokens.navyPrimary,
    this.borderColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusFull),
        border: Border.all(
          color: borderColor ?? foregroundColor.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foregroundColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontFamilyFallback: AppTypography.fontFamilyFallback,
                fontSize: AppTokens.fontSizeMicro,
                fontWeight: FontWeight.w700,
                color: foregroundColor,
                height: 1.2,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class BzAiPill extends StatelessWidget {
  final String label;

  const BzAiPill({
    super.key,
    this.label = 'AI Powered',
  });

  @override
  Widget build(BuildContext context) {
    return BzBadgePill(
      label: label,
      backgroundColor: AppTokens.aiSurface,
      foregroundColor: AppTokens.aiAccent,
      borderColor: AppTokens.aiBorder,
      icon: Icons.auto_awesome_rounded,
    );
  }
}

class BzDialogHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final Color badgeColor;

  const BzDialogHeader({
    super.key,
    required this.title,
    required this.icon,
    this.iconColor = AppTokens.navyPrimary,
    this.badgeColor = AppTokens.surfaceSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(AppTokens.space8),
          decoration: BoxDecoration(
            color: badgeColor,
            borderRadius: BorderRadius.circular(AppTokens.radiusMd + 2),
          ),
          child: Icon(icon, size: 20, color: iconColor),
        ),
        const SizedBox(width: AppTokens.space12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontFamilyFallback: AppTypography.fontFamilyFallback,
              fontSize: 17.0,
              fontWeight: FontWeight.w800,
              color: AppTokens.navyDark,
              height: 1.25,
            ),
          ),
        ),
      ],
    );
  }
}

class BzSheetContainer extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final IconData? icon;
  final Color iconColor;
  final Color iconBgColor;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const BzSheetContainer({
    super.key,
    this.title,
    this.subtitle,
    this.icon,
    this.iconColor = AppTokens.accentOrange,
    this.iconBgColor = AppTokens.accentOrangeLight,
    required this.child,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.90;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: AppTokens.surfaceWhite,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.sheetRadius),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: padding ??
              EdgeInsets.fromLTRB(20, 12, 20, 20 + viewInsets),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: AppTokens.borderMedium,
                      borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                    ),
                  ),
                ),
                if (title != null) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (icon != null) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: iconBgColor,
                            borderRadius:
                                BorderRadius.circular(AppTokens.innerRadius),
                          ),
                          child: Icon(icon, size: 20, color: iconColor),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title!,
                              style: const TextStyle(
                                fontFamily: AppTypography.fontFamily,
                                fontFamilyFallback:
                                    AppTypography.fontFamilyFallback,
                                fontSize: AppTokens.fontSizeCardTitle,
                                fontWeight: FontWeight.w800,
                                color: AppTokens.navyDark,
                                height: 1.25,
                              ),
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: 3),
                              Text(
                                subtitle!,
                                style: const TextStyle(
                                  fontFamily: AppTypography.fontFamily,
                                  fontFamilyFallback:
                                      AppTypography.fontFamilyFallback,
                                  fontSize: AppTokens.fontSizeCaption,
                                  color: AppTokens.textSecondary,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppTokens.textSecondary,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Divider(color: AppTokens.borderLight, height: 1),
                  const SizedBox(height: 16),
                ],
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BzEmptyStateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;
  final Color accentColor;

  const BzEmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
    this.accentColor = AppTokens.navyPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return BzSurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.08),
              shape: BoxShape.circle,
              border: Border.all(color: accentColor.withValues(alpha: 0.14)),
            ),
            child: Icon(icon, size: 28, color: accentColor),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontFamilyFallback: AppTypography.fontFamilyFallback,
              fontSize: AppTokens.fontSizeCardTitle,
              fontWeight: FontWeight.w800,
              color: AppTokens.navyDark,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontFamilyFallback: AppTypography.fontFamilyFallback,
              fontSize: AppTokens.fontSizeCaption,
              color: AppTokens.textSecondary,
              height: 1.45,
            ),
          ),
          if (action != null) ...[
            const SizedBox(height: 18),
            action!,
          ],
        ],
      ),
    );
  }
}

class BzKeyValueRow extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasize;
  final Color? valueColor;
  final EdgeInsetsGeometry padding;

  const BzKeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasize = false,
    this.valueColor,
    this.padding = const EdgeInsets.symmetric(vertical: 4),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontFamilyFallback: AppTypography.fontFamilyFallback,
                fontSize: emphasize
                    ? AppTokens.fontSizeSecondaryBody
                    : AppTokens.fontSizeCaption,
                fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
                color: emphasize
                    ? AppTokens.navyDark
                    : AppTokens.textSecondary,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            flex: 4,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontFamilyFallback: AppTypography.fontFamilyFallback,
                fontSize: emphasize
                    ? AppTokens.fontSizePrimaryBody
                    : AppTokens.fontSizeCaption,
                fontWeight: emphasize ? FontWeight.w800 : FontWeight.w700,
                color: valueColor ?? AppTokens.navyDark,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
