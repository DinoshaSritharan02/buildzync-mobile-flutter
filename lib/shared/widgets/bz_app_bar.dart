import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

/// Standard branded AppBar for BuildZync Mobile
class BzAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool showBackButton;

  const BzAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.showBackButton = true,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(
        title,
        style: Theme.of(context).appBarTheme.titleTextStyle ??
            const TextStyle(
              color: AppTokens.textOnNavy,
              fontSize: AppTokens.fontSizeSectionHeading,
              fontWeight: FontWeight.w700,
            ),
      ),
      backgroundColor: AppTokens.navyPrimary,
      foregroundColor: AppTokens.textOnNavy,
      elevation: 0,
      centerTitle: false,
      leading: leading ??
          (showBackButton && Navigator.of(context).canPop()
              ? IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                )
              : null),
      actions: actions,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
