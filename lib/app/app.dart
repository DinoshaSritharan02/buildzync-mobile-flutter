import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/localization/locale_provider.dart';
import '../core/network/global_realtime_sync_host.dart';
import '../core/update/app_update_dialog.dart';
import '../l10n/app_localizations.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import '../shared/theme/app_theme.dart';
import '../shared/theme/app_tokens.dart';
import 'providers/app_providers.dart';
import 'routes/app_router.dart';
import 'routes/route_paths.dart';

class BuildZyncApp extends ConsumerStatefulWidget {
  const BuildZyncApp({super.key});

  @override
  ConsumerState<BuildZyncApp> createState() => _BuildZyncAppState();
}

class _BuildZyncAppState extends ConsumerState<BuildZyncApp> {
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();
  BuildZyncBackButtonDispatcher? _backButtonDispatcher;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(authNotifierProvider.notifier).restoreSession();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final appName = ref.watch(appNameProvider);
    final router = ref.watch(routerProvider);
    final localeCode = ref.watch(localeNotifierProvider);

    if (_backButtonDispatcher == null ||
        _backButtonDispatcher!.router != router) {
      _backButtonDispatcher = BuildZyncBackButtonDispatcher(
        router: router,
        scaffoldMessengerKey: _scaffoldMessengerKey,
      );
    }

    return MaterialApp.router(
      title: appName,
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _scaffoldMessengerKey,
      theme: AppTheme.light,
      locale: Locale(localeCode),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routeInformationProvider: router.routeInformationProvider,
      routeInformationParser: router.routeInformationParser,
      routerDelegate: router.routerDelegate,
      backButtonDispatcher: _backButtonDispatcher,
      scrollBehavior: const BuildZyncScrollBehavior(),
      builder: (context, child) {
        final topInset = MediaQuery.paddingOf(context).top;
        return GlobalRealtimeSyncHost(
          child: AppUpdateCheckerHost(
            navigatorKey: router.routerDelegate.navigatorKey,
            child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: AppTheme.defaultSystemOverlayStyle,
            child: ColoredBox(
              color: AppTokens.backgroundLight,
              child: SafeArea(
                top: false,
                left: false,
                right: false,
                bottom: true,
                child: Stack(
                  children: [
                    child ?? const SizedBox.shrink(),
                    if (topInset > 0)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: topInset,
                        child: const IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppTokens.statusBarBackground,
                              border: Border(
                                bottom: BorderSide(
                                  color: Color(0x28FFFFFF),
                                  width: 0.75,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        );
      },
    );
  }
}

/// Custom scroll behavior that eliminates elastic rubber-band stretching
/// and prevents jumpy snapping across mobile and desktop pointer devices.
class BuildZyncScrollBehavior extends MaterialScrollBehavior {
  const BuildZyncScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };

  @override
  Widget buildOverscrollIndicator(
      BuildContext context, Widget child, ScrollableDetails details) {
    // Eliminates the elastic stretch overscroll indicator on Android 12+
    return child;
  }

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    // Provides smooth clamping scroll physics instead of elastic bounce
    return const ClampingScrollPhysics();
  }
}

/// Global Android system Back button dispatcher:
/// - Pops active dialogs/bottom sheets/previous routes normally.
/// - When no previous route exists (e.g., reached via `context.go`), navigates
///   safely to `/home` instead of abruptly closing the app.
/// - 3 rapid consecutive back presses (within 1.6s each) from ANY screen exit
///   the app cleanly via `SystemNavigator.pop()`.
class BuildZyncBackButtonDispatcher extends RootBackButtonDispatcher {
  BuildZyncBackButtonDispatcher({
    required this.router,
    required this.scaffoldMessengerKey,
  });

  final GoRouter router;
  final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey;

  static const Duration _rapidTapWindow = Duration(milliseconds: 1600);
  int _rapidBackCount = 0;
  DateTime? _lastBackAt;

  void _showExitHint(int remainingTaps) {
    final messenger = scaffoldMessengerKey.currentState;
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            remainingTaps == 1
                ? 'Press back 1 more time to exit BuildZync'
                : 'Press back $remainingTaps more times to exit BuildZync',
          ),
          duration: const Duration(milliseconds: 1500),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        ),
      );
  }

  @override
  Future<bool> didPopRoute() async {
    final now = DateTime.now();
    final isRapidFollowUp =
        _lastBackAt != null && now.difference(_lastBackAt!) <= _rapidTapWindow;
    _rapidBackCount = isRapidFollowUp ? _rapidBackCount + 1 : 1;
    _lastBackAt = now;

    // 3 rapid consecutive back presses from ANY screen exit the app.
    if (_rapidBackCount >= 3) {
      _rapidBackCount = 0;
      _lastBackAt = null;
      scaffoldMessengerKey.currentState?.hideCurrentSnackBar();
      await SystemNavigator.pop();
      return true;
    }

    // 1. Let open modals, dialogs, bottom sheets, PopScopes, or stacked routes pop first.
    final navState = router.routerDelegate.navigatorKey.currentState;
    final hasModalOrChildRoute =
        (navState?.canPop() ?? false) || router.canPop();
    if (hasModalOrChildRoute) {
      final handled = await super.didPopRoute();
      if (handled) {
        if (_rapidBackCount == 2) {
          _showExitHint(1);
        }
        return true;
      }
    }

    // 2. Dead-end route (no previous page in stack): route back to Home instead of exiting.
    final currentPath = router.routerDelegate.currentConfiguration.uri.path;
    final isOnHome = currentPath == RoutePaths.home;
    final isPreAuthEntry =
        currentPath == RoutePaths.splash ||
        currentPath == RoutePaths.start ||
        currentPath == RoutePaths.welcome ||
        currentPath == RoutePaths.welcomeAlias;

    if (!isOnHome && !isPreAuthEntry) {
      router.go(RoutePaths.home);
      if (_rapidBackCount == 2) {
        _showExitHint(1);
      }
      return true;
    }

    // 3. On Home (or entry): remain in app and guide user on remaining back taps.
    _showExitHint(3 - _rapidBackCount);
    return true;
  }
}
