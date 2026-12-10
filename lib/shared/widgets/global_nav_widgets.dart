import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/route_paths.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/profile/presentation/providers/profile_providers.dart';
import '../../features/workspace/presentation/providers/workspace_providers.dart';
import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Global 3-Tab Bottom Navigation Bar matching BuildZync Project Owner Prototype:
/// - Floating curved pill with dark navy gradient (height 66, radius 33)
/// - 3 items: Home, Explore, Projects
/// - Active item has vibrant orange gradient pill with subtle glow
class GlobalBottomBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemTapped;

  const GlobalBottomBar({
    super.key,
    required this.selectedIndex,
    required this.onItemTapped,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.transparent,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 3, 14, 10),
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.14),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppTokens.navyDark.withValues(alpha: 0.28),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: AppTokens.accentOrange.withValues(alpha: 0.14),
                  blurRadius: 14,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
            child: Row(
              children: [
                Expanded(
                  child: _buildNavItem(
                    index: 0,
                    icon: Icons.home_rounded,
                    label: 'Home',
                    isSelected: selectedIndex == 0,
                  ),
                ),
                Expanded(
                  child: _buildNavItem(
                    index: 1,
                    icon: Icons.explore_rounded,
                    label: 'Explore',
                    isSelected: selectedIndex == 1,
                  ),
                ),
                Expanded(
                  child: _buildNavItem(
                    index: 2,
                    icon: Icons.domain_rounded,
                    label: 'Projects',
                    isSelected: selectedIndex == 2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    required bool isSelected,
  }) {
    return InkWell(
      onTap: () => onItemTapped(index),
      borderRadius: BorderRadius.circular(24),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: isSelected
              ? const EdgeInsets.symmetric(horizontal: 12, vertical: 6)
              : const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(
                    colors: [Color(0xFFFF8514), Color(0xFFFF5E00)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isSelected ? null : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: const Color(0xFFFF7A00).withValues(alpha: 0.42),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected ? Colors.white : const Color(0xFF94A3B8),
                size: 17,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: TextStyle(
                    color: isSelected ? Colors.white : AppTokens.textMuted,
                    fontSize: AppTokens.fontSizeMicro,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    fontFamily: AppTypography.fontFamily,
                    fontFamilyFallback: AppTypography.fontFamilyFallback,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Global Top Bar Header with authentic white-and-orange logo, notification bell and profile
class GlobalAppHeader extends ConsumerWidget implements PreferredSizeWidget {
  final bool showBack;
  final VoidCallback? onBack;

  const GlobalAppHeader({super.key, this.showBack = false, this.onBack});

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final avatarUrl = authState.isGuest
        ? null
        : ref
              .watch(profileNotifierProvider)
              .asData
              ?.value
              .avatarUrl
              ?.trim();
    final hasAvatar = avatarUrl != null && avatarUrl.isNotEmpty;

    return AppBar(
      backgroundColor: AppTokens.navyPrimary,
      elevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
      ),
      title: Row(
        children: [
          if (showBack) ...[
            IconButton(
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              onPressed:
                  onBack ??
                  () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(RoutePaths.welcome);
                    }
                  },
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 12),
          ],
          Image.asset(
            'assets/brand/buildzync_logo.png',
            height: 32,
            cacheHeight: 96,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const Text(
              'BuildZync',
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontFamilyFallback: AppTypography.fontFamilyFallback,
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      actions: [
        Consumer(
          builder: (context, ref, _) {
            final authState = ref.watch(authNotifierProvider);
            final unreadCount = authState.isGuest
                ? 0
                : (ref.watch(unreadAppNotificationsCountProvider(null)).value ?? 0);
            return IconButton(
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  if (unreadCount > 0)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppTokens.constructionOrange,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppTokens.navyDark,
                            width: 1.2,
                          ),
                        ),
                        constraints: const BoxConstraints(minWidth: 17),
                        child: Text(
                          unreadCount > 99 ? '99+' : '$unreadCount',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              tooltip: 'Notifications',
              onPressed: () {
                ref.invalidate(appNotificationsProvider(null));
                context.push('/notifications');
              },
            );
          },
        ),
        Center(
          child: Container(
            height: 18,
            width: 1,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            color: Colors.white.withValues(alpha: 0.16),
          ),
        ),
        IconButton(
          icon: hasAvatar
              ? Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.75),
                      width: 1.5,
                    ),
                  ),
                  child: ClipOval(
                    child: Image.network(
                      avatarUrl,
                      width: 32,
                      height: 32,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: Colors.white.withValues(alpha: 0.08),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.account_circle_outlined,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                )
              : Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.account_circle_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
          tooltip: 'Profile & Settings',
          onPressed: () {
            if (authState.isGuest) {
              context.push(RoutePaths.auth);
            } else {
              context.push(RoutePaths.profile);
            }
          },
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}

/// Global Shell Scaffold hosting Home, Explore, and Projects with the 3-button bottom bar
class GlobalShellScaffold extends StatelessWidget {
  final Widget child;

  const GlobalShellScaffold({super.key, required this.child});

  int _calculateSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/contractor') || location.startsWith('/explore')) {
      return 1;
    }
    if (location.startsWith('/project') ||
        location.startsWith('/my-projects')) {
      return 2;
    }
    return 0; // Default to Home
  }

  void _onItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go(RoutePaths.home);
        break;
      case 1:
        context.go(RoutePaths.contractorDirectory);
        break;
      case 2:
        context.go(RoutePaths.myProjects);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _calculateSelectedIndex(context);

    return Scaffold(
      backgroundColor: AppTokens.backgroundLight,
      appBar: const GlobalAppHeader(),
      body: child,
      bottomNavigationBar: GlobalBottomBar(
        selectedIndex: selectedIndex,
        onItemTapped: (index) => _onItemTapped(index, context),
      ),
    );
  }
}
