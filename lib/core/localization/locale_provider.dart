import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Centralized Riverpod State Provider for Trilingual Application Locale ('en', 'ta', 'si')
class LocaleNotifier extends Notifier<String> {
  @override
  String build() {
    return 'en';
  }

  void setLocale(String localeCode) {
    if (localeCode == 'en' || localeCode == 'ta' || localeCode == 'si') {
      state = localeCode;
    }
  }
}

final localeNotifierProvider = NotifierProvider<LocaleNotifier, String>(() {
  return LocaleNotifier();
});
