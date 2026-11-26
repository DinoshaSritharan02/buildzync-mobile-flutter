import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/route_paths.dart';
import '../../../core/errors/exceptions.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/buildzync_button.dart';
import '../../auth/presentation/owner_onboarding_screen.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import '../domain/user_profile.dart';
import 'providers/profile_providers.dart';

/// OWN-SCR-033: Account, Profile & Settings Screen (AccountSettingsScreen / /profile)
/// Exactly aligns with Project Owner Prototype:
/// - Executive Avatar with Camera edit badge and initial-letter fallback
/// - Verified Project Owner Status Badge
/// - Profile Details Card with Edit Profile Bottom Sheet
/// - Language Selection Card with persistent locale updates
/// - Secure Sign Out confirmation dialog
class OwnerProfileScreen extends ConsumerWidget {
  const OwnerProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileNotifierProvider);
    final authState = ref.watch(authNotifierProvider);
    final isSigningOut = authState.isAuthenticating;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.navy,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: isSigningOut
                ? null
                : () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(RoutePaths.myProjects);
                    }
                  },
          ),
          title: const Text(
            'Account & Profile',
            style: TextStyle(
              fontSize: AppTypography.fontSizeSectionHeading,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout_rounded, color: Colors.white),
              tooltip: 'Sign Out',
              onPressed: isSigningOut
                  ? null
                  : () => _showSignOutDialog(context, ref),
            ),
          ],
        ),
        body: AppBackground(
          blueprintOpacity: 0.06,
          child: profileAsync.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
            error: (err, stack) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline,
                        size: 48, color: AppColors.error),
                    const SizedBox(height: 16),
                    const Text(
                      'Failed to load profile details',
                      style: TextStyle(
                        fontSize: AppTypography.fontSizeCardTitle,
                        fontWeight: FontWeight.bold,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatBuildZyncErrorMessage(
                        err,
                        fallback: 'Unable to load your profile right now.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: AppTypography.fontSizeSecondaryBody,
                      ),
                    ),
                    const SizedBox(height: 24),
                    BuildZyncButton(
                      text: 'Retry',
                      onPressed: () =>
                          ref.read(profileNotifierProvider.notifier).loadProfile(),
                    ),
                    const SizedBox(height: 12),
                    BuildZyncButton(
                      text: 'Sign Out',
                      icon: Icons.logout_rounded,
                      isOutlined: true,
                      onPressed: isSigningOut
                          ? null
                          : () => _showSignOutDialog(context, ref),
                    ),
                  ],
                ),
              ),
            ),
            data: (profile) => _AuthenticatedProfileContent(profile: profile),
          ),
        ),
      ),
    );
  }

  void _showSignOutDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          'Sign Out',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.navy,
          ),
        ),
        content: const Text(
          'Are you sure you want to sign out of BuildZync?',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('dialog_btn_signout_confirm'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.error,
            ),
            onPressed: () async {
              Navigator.of(dialogCtx).pop();
              await ref.read(authNotifierProvider.notifier).signOut();
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}

class _AuthenticatedProfileContent extends ConsumerWidget {
  final UserProfile profile;

  const _AuthenticatedProfileContent({required this.profile});

  void _showEditProfileSheet(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController(text: profile.name);
    final phoneController = TextEditingController(text: profile.phone ?? '');
    String selectedDistrict =
        OwnerOnboardingScreen.sriLankaDistricts.contains(profile.district)
            ? profile.district!
            : 'Colombo';
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 24,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Edit Profile Details',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.navy,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('modal_input_fullname'),
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Full Name *',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (val) => (val == null || val.trim().length < 3)
                          ? 'Min 3 characters required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Mobile Number *',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Phone number is required';
                        }
                        final clean = val.replaceAll(RegExp(r'[\s\-]'), '');
                        if (!RegExp(r'^(\+94|0)?7[0-9]{8}$').hasMatch(clean)) {
                          return 'Enter valid Sri Lankan number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedDistrict,
                      decoration: const InputDecoration(
                        labelText: 'District *',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                      items: OwnerOnboardingScreen.sriLankaDistricts
                          .map((d) => DropdownMenuItem(
                                value: d,
                                child: Text(d),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setSheetState(() => selectedDistrict = val);
                        }
                      },
                    ),
                    const SizedBox(height: 24),
                    BuildZyncButton(
                      key: const Key('modal_btn_save_profile'),
                      text: 'Save Changes',
                      onPressed: () async {
                        if (formKey.currentState?.validate() ?? false) {
                          final success = await ref
                              .read(profileNotifierProvider.notifier)
                              .updateProfile(
                                name: nameController.text.trim(),
                                phone: phoneController.text.trim(),
                                district: selectedDistrict,
                              );
                          if (ctx.mounted) {
                            Navigator.of(ctx).pop();
                          }
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  success
                                      ? 'Profile updated successfully.'
                                      : 'Could not save profile changes. Please try again.',
                                ),
                                backgroundColor:
                                    success ? null : AppColors.error,
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLocale = ref.watch(localeNotifierProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Executive Avatar & Identity Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder, width: 1.2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x06000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                // Avatar with Camera Overlay
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 34,
                      backgroundColor: AppColors.primaryLight,
                      child: Text(
                        profile.name.isNotEmpty
                            ? profile.name.substring(0, 1).toUpperCase()
                            : 'O',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: AppColors.navy,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.camera_alt_rounded,
                          size: 13,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.name,
                        style: const TextStyle(
                          fontSize: AppTypography.fontSizeSectionHeading,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.successLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.success.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified_user_rounded,
                              size: 12,
                              color: AppColors.success,
                            ),
                            SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Verified Project Owner',
                                style: TextStyle(
                                  fontSize: AppTypography.fontSizeBadge,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.success,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        profile.email,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: AppTypography.fontSizeSecondaryBody,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 2. Profile Details Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder, width: 1.2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x06000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Profile Information',
                        style: TextStyle(
                          fontSize: AppTypography.fontSizeCardTitle,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton.icon(
                      key: const Key('btn_profile_edit'),
                      onPressed: () => _showEditProfileSheet(context, ref),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(50, 30),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 20, color: AppColors.cardBorder),
                _buildInfoTile('Email', profile.email, Icons.mail_outline),
                _buildInfoTile(
                  'Phone Number',
                  (profile.phone?.trim().isNotEmpty ?? false)
                      ? profile.phone!.trim()
                      : 'Not provided',
                  Icons.phone_outlined,
                ),
                _buildInfoTile(
                  'Primary District',
                  (profile.district?.trim().isNotEmpty ?? false)
                      ? profile.district!.trim()
                      : 'Colombo',
                  Icons.location_on_outlined,
                ),
                _buildInfoTile('Account Role', 'Project Owner', Icons.badge_outlined),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. Language Selection Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.cardBorder, width: 1.2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x06000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.translate_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Language Settings',
                        style: TextStyle(
                          fontSize: AppTypography.fontSizeCardTitle,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildLanguageOption(
                  ref: ref,
                  code: 'en',
                  title: 'English',
                  subtitle: 'International & Technical Terms',
                  isSelected: currentLocale == 'en',
                ),
                const SizedBox(height: 8),
                _buildLanguageOption(
                  ref: ref,
                  code: 'ta',
                  title: 'தமிழ்',
                  subtitle: 'Tamil · தமிழ் இடைமுகம்',
                  isSelected: currentLocale == 'ta',
                ),
                const SizedBox(height: 8),
                _buildLanguageOption(
                  ref: ref,
                  code: 'si',
                  title: 'සිංහල',
                  subtitle: 'Sinhala · සිංහල අතුරුමුහුණත',
                  isSelected: currentLocale == 'si',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // 4. Sign Out Button
          BuildZyncButton(
            key: const Key('btn_profile_signout'),
            text: 'Sign Out',
            icon: Icons.logout_rounded,
            isOutlined: true,
            onPressed: () =>
                const OwnerProfileScreen()._showSignOutDialog(context, ref),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildInfoTile(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textMuted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: AppTypography.fontSizeCaption,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: AppTypography.fontSizePrimaryBody,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageOption({
    required WidgetRef ref,
    required String code,
    required String title,
    required String subtitle,
    required bool isSelected,
  }) {
    return InkWell(
      onTap: () {
        ref.read(localeNotifierProvider.notifier).setLocale(code);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFF7ED) : const Color(0xFFFAFAFA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.cardBorder,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: AppTypography.fontSizeButton,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? AppColors.navy : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: AppTypography.fontSizeCaption,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              color: isSelected ? AppColors.primary : AppColors.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
