import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/localization/locale_provider.dart';
import '../core/update/app_update_dialog.dart';
import '../l10n/app_localizations.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import '../shared/theme/app_theme.dart';
import 'providers/app_providers.dart';
import 'routes/app_router.dart';

class BuildZyncApp extends ConsumerStatefulWidget {
  const BuildZyncApp({super.key});

  @override
  ConsumerState<BuildZyncApp> createState() => _BuildZyncAppState();
}

class _BuildZyncAppState extends ConsumerState<BuildZyncApp> {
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

    return MaterialApp.router(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: Locale(localeCode),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
      scrollBehavior: const BuildZyncScrollBehavior(),
      builder: (context, child) => AppUpdateCheckerHost(
        navigatorKey: router.routerDelegate.navigatorKey,
        child: child ?? const SizedBox.shrink(),
      ),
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
