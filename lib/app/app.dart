import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/localization/locale_provider.dart';
import '../l10n/app_localizations.dart';
import '../shared/theme/app_theme.dart';
import 'providers/app_providers.dart';
import 'routes/app_router.dart';

class BuildZyncApp extends ConsumerWidget {
  const BuildZyncApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
