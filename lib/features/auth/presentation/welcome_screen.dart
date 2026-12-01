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
import '../../../shared/widgets/safe_asset_image.dart';

/// OWN-SCR-003: Welcome & Guest Entry Gate
/// Authentic Project Owner Prototype welcome layout:
/// - Curved dark navy header with left-aligned BuildZync logo and language pill
/// - Photographic hero image with a Sri Lankan construction setting
/// - "Plan. Build. Stay in control." typography
/// - Primary Explore Contractors & Sign In / Register actions
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLocale = ref.watch(localeNotifierProvider);
    final l10n = AppLocalizations.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: AppBackground(
          blueprintOpacity: 0.10,
          child: Column(
            children: [
              // Curved Bottom Dark Navy Header with Left-Aligned Logo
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
                    padding: const EdgeInsets.fromLTRB(18, 12, 16, 16),
                    child: Row(
                      children: [
                        // Left-aligned BuildZync logo
                        Image.asset(
                          'assets/brand/buildzync_logo.png',
                          height: 32,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                              Text(
                                l10n?.appTitle ?? 'BuildZync',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                        ),
                        const Spacer(),
                        Tooltip(
                          message: l10n?.changeLanguageTooltip ?? 'Change language',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => context.push(RoutePaths.languageSelection),
                            child: Semantics(
                              button: true,
                              label: l10n?.changeLanguageTooltip ?? 'Change language',
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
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
                                      color: AppColors.primary,
                                      size: 13,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      currentLocale.toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: AppTypography.fontSizeBadge,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Container(
                          height: 16,
                          width: 1,
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          color: Colors.white.withValues(alpha: 0.18),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.verified_user_outlined,
                                color: AppColors.primary,
                                size: 13,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                l10n?.ownerPortalBadge ?? 'Owner Portal',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: AppTypography.fontSizeBadge,
                                  fontWeight: FontWeight.w700,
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
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Hero Image card with real photographic asset from reference
                        Semantics(
                          label: l10n?.welcomeHeroImageLabel ?? 'Construction team collaborating on site',
                          image: true,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: const SafeAssetImage(
                                assetPath: 'assets/images/landing_construction_v2.png',
                                height: 228,
                                fit: BoxFit.cover,
                                alignment: Alignment.bottomCenter,
                                borderRadius: 20,
                                fallbackIcon: Icons.engineering_rounded,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Subhead and Main Heading
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              (l10n?.appTitle ?? 'BuildZync').toUpperCase(),
                              style: const TextStyle(
                                fontSize: AppTypography.fontSizeNavigation,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                                color: AppColors.primary,
                              ),
                            ),
                            Container(
                              width: 4,
                              height: 4,
                              decoration: const BoxDecoration(
                                color: AppColors.textMuted,
                                shape: BoxShape.circle,
                              ),
                            ),
                            Text(
                              l10n?.welcomeWorkspaceSubtitle ?? 'Project Owner Mobile Workspace',
                              style: const TextStyle(
                                fontSize: AppTypography.fontSizeNavigation,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              fontSize: AppTypography.fontSizeDisplay,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                              height: 1.15,
                              fontFamily: 'Inter',
                            ),
                            children: [
                              TextSpan(
                                text: '${l10n?.welcomeHeroHeadingPrimary ?? 'Plan. Build.'}\n',
                              ),
                              TextSpan(
                                text: l10n?.welcomeHeroHeadingAccent ?? 'Stay in control.',
                                style: const TextStyle(color: AppColors.primary),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n?.welcomeDescription ??
                              'Find contractors and manage your construction journey in one place.',
                          style: const TextStyle(
                            fontSize: AppTypography.fontSizePrimaryBody,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // CTA 1: Explore Contractors (Guest Browse)
                        BuildZyncButton(
                          text: l10n?.welcomeExploreContractorsButton ?? 'Explore Contractors',
                          icon: Icons.search,
                          onPressed: () {
                            context.go(RoutePaths.contractorDirectory);
                          },
                        ),
                        const SizedBox(height: 12),

                        // CTA 2: Get Started / Sign In
                        BuildZyncButton(
                          text: l10n?.welcomeGetStartedButton ?? 'Get Started (Sign In / Register)',
                          icon: Icons.login_rounded,
                          isOutlined: true,
                          onPressed: () {
                            context.push(RoutePaths.auth);
                          },
                        ),
                        const SizedBox(height: 12),

                        // CTA 3: Continue as Guest (Home Dashboard)
                        Center(
                          child: TextButton.icon(
                            onPressed: () {
                              context.go(RoutePaths.home);
                            },
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            label: Text(
                              l10n?.welcomeContinueAsGuestButton ?? 'Continue as Guest',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Create Account Link
                        Center(
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                '${l10n?.welcomeNewToBuildZync ?? 'New to BuildZync?'} ',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: AppTypography.fontSizeSecondaryBody,
                                ),
                              ),
                              Semantics(
                                button: true,
                                label: l10n?.welcomeCreateAccountLink ?? 'Create an account',
                                child: GestureDetector(
                                  onTap: () {
                                    context.push(
                                      Uri(
                                        path: RoutePaths.auth,
                                        queryParameters: {'mode': 'register'},
                                      ).toString(),
                                    );
                                  },
                                  child: Text(
                                    l10n?.welcomeCreateAccountLink ?? 'Create an account',
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontSize: AppTypography.fontSizeSecondaryBody,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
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
            ],
          ),
        ),
      ),
    );
  }
}
