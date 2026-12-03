import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/route_paths.dart';
import '../theme/app_tokens.dart';

/// Standard branded AppBar for BuildZync Mobile
class BzAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Widget? titleWidget;
  final List<Widget>? actions;
  final Widget? leading;
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final bool flatBottom;

  const BzAppBar({
    super.key,
    required this.title,
    this.titleWidget,
    this.actions,
    this.leading,
    this.showBackButton = true,
    this.onBackPressed,
    this.flatBottom = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget? backButton;
    if (showBackButton) {
      backButton = IconButton(
        icon: const Icon(Icons.arrow_back, size: 20),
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
            style:
                Theme.of(context).appBarTheme.titleTextStyle ??
                const TextStyle(
                  color: AppTokens.textOnNavy,
                  fontSize: AppTokens.fontSizeSectionHeading,
                  fontWeight: FontWeight.w700,
                ),
          ),
      backgroundColor: AppTokens.navyPrimary,
      foregroundColor: AppTokens.textOnNavy,
      elevation: 0,
      shape: flatBottom
          ? const RoundedRectangleBorder()
          : const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
            ),
      centerTitle: false,
      leading: leading ?? backButton,
      actions: actions,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
