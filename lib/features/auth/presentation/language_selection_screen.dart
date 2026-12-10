import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/route_paths.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/buildzync_button.dart';

class _LanguageOption {
  final String code;
  final String badge;
  final String nativeTitle;
  final String subtitle;
  final String previewTagline;

  const _LanguageOption({
    required this.code,
    required this.badge,
    required this.nativeTitle,
    required this.subtitle,
    required this.previewTagline,
  });
}

/// OWN-SCR-002: Language Selection Screen
/// Choose active UI language (English, தமிழ், සිංහල) with persistent Riverpod session integration.
class LanguageSelectionScreen extends ConsumerWidget {
  const LanguageSelectionScreen({super.key});

  static const List<_LanguageOption> _options = [
    _LanguageOption(
      code: 'en',
      badge: 'EN',
      nativeTitle: 'English',
      subtitle: 'International & Technical Terms',
      previewTagline: 'Plan. Build. Stay in control.',
    ),
    _LanguageOption(
      code: 'ta',
      badge: 'த',
      nativeTitle: 'தமிழ்',
      subtitle: 'Tamil · தமிழ் இடைமுகம்',
      previewTagline: 'திட்டமிடுங்கள். கட்டுங்கள். கட்டுப்பாட்டில் இருங்கள்.',
    ),
    _LanguageOption(
      code: 'si',
      badge: 'සිං',
      nativeTitle: 'සිංහල',
      subtitle: 'Sinhala · සිංහල අතුරුමුහුණත',
      previewTagline: 'සැලසුම් කරන්න. ගොඩනඟන්න. පාලනය තබාගන්න.',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedCode = ref.watch(localeNotifierProvider);
    final l10n = AppLocalizations.of(context);
    final router = GoRouter.maybeOf(context);
    final canGoBack = router?.canPop() ?? Navigator.maybeOf(context)?.canPop() ?? false;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: AppBackground(
          blueprintOpacity: 0.06,
          child: Column(
            children: [
              // Curved Bottom Dark Navy Header with Left-aligned Logo
              Container(
                decoration: BoxDecoration(
                  color: AppColors.navy,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(22),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navy.withValues(alpha: 0.16),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 16, 14),
                    child: Row(
                      children: [
                        if (canGoBack) ...[
                          IconButton(
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                            tooltip: l10n?.backTooltip ?? 'Back',
                            onPressed: () {
                              if (router != null && router.canPop()) {
                                context.pop();
                              } else if (Navigator.maybeOf(context)?.canPop() ?? false) {
                                Navigator.of(context).pop();
                              } else if (router != null) {
                                context.go(RoutePaths.welcome);
                              }
                            },
                          ),
                          const SizedBox(width: 4),
                        ] else
                          const SizedBox(width: 6),
                        // Left-aligned BuildZync Logo
                        Image.asset(
                          'assets/brand/buildzync_logo.png',
                          height: 30,
                          cacheHeight: 90,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                              const Text(
                                'BuildZync',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.translate_rounded,
                                size: 13,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                l10n?.languageSelectionBadge ?? 'Language',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: AppTypography.fontSizeBadge,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              Expanded(
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n?.preferredLanguageEyebrow ?? 'PREFERRED LANGUAGE',
                          style: const TextStyle(
                            fontSize: AppTypography.fontSizeCaption,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.3,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n?.selectYourLanguageTitle ??
                              'Select Your Language',
                          style: const TextStyle(
                            fontSize: AppTypography.fontSizeMainHeading,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n?.selectYourLanguageSubtitle ??
                              'Choose how BuildZync communicates across tenders, milestones, and site approvals.',
                          style: const TextStyle(
                            fontSize: AppTypography.fontSizeSecondaryBody,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Language Choice Cards
                        ..._options.map((opt) {
                          final isSelected = selectedCode == opt.code;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: InkWell(
                              key: Key('lang_option_${opt.code}'),
                              borderRadius: BorderRadius.circular(16),
                              onTap: () {
                                ref
                                    .read(localeNotifierProvider.notifier)
                                    .setLocale(opt.code);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOutCubic,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFFFFF7ED)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.cardBorder,
                                    width: isSelected ? 1.6 : 1.1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: isSelected
                                          ? AppColors.primary.withValues(
                                              alpha: 0.12,
                                            )
                                          : const Color(0x06000000),
                                      blurRadius: isSelected ? 14 : 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    AnimatedContainer(
                                      duration: const Duration(milliseconds: 180),
                                      width: 46,
                                      height: 46,
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppColors.primary
                                            : const Color(0xFFF1F5F9),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        opt.badge,
                                        style: TextStyle(
                                          fontSize: AppTypography.fontSizeButton,
                                          fontWeight: FontWeight.w800,
                                          color: isSelected
                                              ? Colors.white
                                              : AppColors.navy,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            opt.nativeTitle,
                                            style: const TextStyle(
                                              fontSize: AppTypography.fontSizeCardTitle,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.navy,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            opt.subtitle,
                                            style: const TextStyle(
                                              fontSize: AppTypography.fontSizeCaption,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            opt.previewTagline,
                                            style: TextStyle(
                                              fontSize: AppTypography.fontSizeBadge,
                                              color: isSelected
                                                  ? AppColors.primaryDark
                                                  : AppColors.textMuted,
                                              fontWeight: isSelected
                                                  ? FontWeight.w600
                                                  : FontWeight.normal,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      isSelected
                                          ? Icons.radio_button_checked
                                          : Icons.radio_button_off,
                                      color: isSelected
                                          ? AppColors.primary
                                          : AppColors.textMuted,
                                      size: 22,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),

                        const SizedBox(height: 24),

                        // Continue Button
                        BuildZyncButton(
                          key: const Key('btn_language_continue'),
                          text: l10n?.continueButton ?? 'Continue',
                          icon: Icons.arrow_forward_rounded,
                          onPressed: () {
                            if (router != null) {
                              if (router.canPop()) {
                                context.pop();
                              } else {
                                context.go(RoutePaths.welcome);
                              }
                            } else if (Navigator.maybeOf(context)?.canPop() ?? false) {
                              Navigator.of(context).pop();
                            }
                          },
                        ),
                      ],
                    ),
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
