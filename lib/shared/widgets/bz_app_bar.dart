import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/route_paths.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Standard branded AppBar for BuildZync Mobile
class BzAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final Widget? leading;
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final bool flatBottom;
  final PreferredSizeWidget? bottom;

  const BzAppBar({
    super.key,
    required this.title,
    this.titleWidget,
    this.actions,
    this.leading,
    this.showBackButton = true,
    this.onBackPressed,
    this.flatBottom = false,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    Widget? backButton;
    if (showBackButton) {
      backButton = IconButton(
        icon: const Icon(Icons.arrow_back_rounded, size: 22),
        tooltip: 'Back',
        onPressed:
            onBackPressed ??
            () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                context.go(RoutePaths.myProjects);
              }
            },
      );
    }

    return AppBar(
      title:
          titleWidget ??
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                Theme.of(context).appBarTheme.titleTextStyle ??
                const TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontFamilyFallback: AppTypography.fontFamilyFallback,
                  color: AppTokens.textOnNavy,
                  fontSize: AppTokens.fontSizeSectionHeading,
                  fontWeight: FontWeight.w700,
                ),
          ),
      backgroundColor: AppTokens.navyPrimary,
      foregroundColor: AppTokens.textOnNavy,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: flatBottom
          ? const RoundedRectangleBorder()
          : const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
            ),
      centerTitle: false,
      leading: leading ?? backButton,
      actions: actions,
      bottom: bottom,
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(
        kToolbarHeight + (bottom?.preferredSize.height ?? 0),
      );
}
