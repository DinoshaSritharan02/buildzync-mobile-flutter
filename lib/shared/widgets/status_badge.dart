import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Semantic Status Badge for BuildZync project entities.
class StatusBadge extends StatelessWidget {
  final String status;
  final String? label;
  final double? fontSize;
  final EdgeInsetsGeometry? padding;

  const StatusBadge({
    super.key,
    required this.status,
    this.label,
    this.fontSize,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final (backgroundColor, textColor, borderColor) = _resolveColors(status);
    final effectiveSize =
        (fontSize ?? AppTokens.fontSizeBadge) < AppTokens.fontSizeMicro
            ? AppTokens.fontSizeMicro
            : (fontSize ?? AppTokens.fontSizeBadge);

    return Container(
      padding: padding ??
          const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: AppTokens.space4,
          ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusFull),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Text(
        label ?? _formatStatus(status),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontFamilyFallback: AppTypography.fontFamilyFallback,
          color: textColor,
          fontSize: effectiveSize,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.15,
          height: 1.2,
        ),
      ),
    );
  }

  static (Color, Color, Color) _resolveColors(String status) {
    final normalized = status.toUpperCase().replaceAll('_', '');

    switch (normalized) {
      case 'ACTIVE':
      case 'COMPLETED':
      case 'ACCEPTED':
      case 'VERIFIED':
        return (
          AppTokens.emeraldLight,
          AppTokens.emeraldDark,
          AppTokens.emerald.withValues(alpha: 0.4),
        );

      case 'INPROGRESS':
      case 'REPORTED':
      case 'PUBLISHED':
      case 'TENDER':
      case 'BIDDING':
      case 'INVITED':
        return (
          AppTokens.infoBlueLight,
          AppTokens.infoBlue,
          AppTokens.infoBlue.withValues(alpha: 0.4),
        );

      case 'PENDING':
      case 'SELECTED':
      case 'AWAITINGCONFIRMATION':
      case 'SUBMITTED':
      case 'UNDERREVIEW':
        return (
          AppTokens.amberLight,
          AppTokens.amberDark,
          AppTokens.amber.withValues(alpha: 0.4),
        );

      case 'FLAGGED':
      case 'FLAGGEDISSUE':
      case 'CORRECTIONREQUIRED':
      case 'VARIATIONREQUESTED':
        return (
          AppTokens.constructionOrangeLight,
          AppTokens.constructionOrange,
          AppTokens.constructionOrange.withValues(alpha: 0.4),
        );

      case 'REJECTED':
      case 'DECLINED':
      case 'CANCELLED':
      case 'SUSPENDED':
      case 'DEFECT':
        return (
          AppTokens.dangerRedLight,
          AppTokens.dangerRed,
          AppTokens.dangerRed.withValues(alpha: 0.4),
        );

      case 'DRAFT':
      default:
        return (
          AppTokens.surfaceSecondary,
          AppTokens.textSecondary,
          AppTokens.borderMedium,
        );
    }
  }

  static String _formatStatus(String status) {
    if (status.isEmpty) return '';
    // Format "FLAGGED_ISSUE" to "Flagged Issue"
    return status
        .split('_')
        .map((word) => word.isEmpty
            ? ''
            : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}')
        .join(' ');
  }
}
