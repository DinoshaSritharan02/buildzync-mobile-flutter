import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/route_paths.dart';
import '../../../core/errors/exceptions.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/update/app_update_dialog.dart';
import '../../../core/update/app_update_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_tokens.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/buildzync_button.dart';
import '../../../shared/widgets/owner_ui_kit.dart';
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
          backgroundColor: AppTokens.navyPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
          ),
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
            'Account & Settings',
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
        title: const BzDialogHeader(
          title: 'Sign Out',
          icon: Icons.logout_rounded,
          iconColor: AppTokens.dangerRed,
          badgeColor: AppTokens.dangerRedLight,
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
              final authNotifier = ref.read(authNotifierProvider.notifier);
              final router = GoRouter.maybeOf(context);
              Navigator.of(dialogCtx).pop();
              await authNotifier.signOut();
              if (context.mounted) {
                router?.go(RoutePaths.auth);
              }
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}

class _AuthenticatedProfileContent extends ConsumerStatefulWidget {
  final UserProfile profile;

  const _AuthenticatedProfileContent({required this.profile});

  @override
  ConsumerState<_AuthenticatedProfileContent> createState() =>
      _AuthenticatedProfileContentState();
}

class _AuthenticatedProfileContentState
    extends ConsumerState<_AuthenticatedProfileContent> {
  bool _uploadingAvatar = false;
  Uint8List? _localPreviewBytes;
  bool _checkingUpdate = false;
  InstalledAppVersion? _installedVersion;

  UserProfile get profile => widget.profile;

  @override
  void initState() {
    super.initState();
    _loadInstalledVersion();
  }

  Future<void> _loadInstalledVersion() async {
    try {
      final v = await ref.read(appUpdateServiceProvider).getInstalledVersion();
      if (mounted && v != null) {
        setState(() => _installedVersion = v);
      }
    } catch (_) {
      // Ignore on non-Android platforms or tests
    }
  }

  Future<void> _handleCheckForUpdates() async {
    if (_checkingUpdate) return;
    setState(() => _checkingUpdate = true);
    try {
      final service = ref.read(appUpdateServiceProvider);
      final installed = await service.getInstalledVersion();
      final update = await service.checkForUpdate();
      if (!mounted) return;

      ref.read(availableAppUpdateProvider.notifier).setUpdate(update);
      if (installed != null) {
        setState(() => _installedVersion = installed);
      }

      if (update != null) {
        await showDialog<void>(
          context: context,
          barrierDismissible: !update.mandatory,
          builder: (_) => AppUpdateDialog(info: update, service: service),
        );
      } else {
        final verLabel = installed != null
            ? 'v${installed.versionName} (Build ${installed.versionCode})'
            : 'the latest version';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('You are already on $verLabel.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not check for updates right now. Please try again.'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _checkingUpdate = false);
      }
    }
  }

  Future<void> _pickAndUploadAvatar() async {
    if (_uploadingAvatar) return;
    final picked = await FilePicker.pickFile(
      type: FileType.image,
    );
    if (picked == null || !mounted) return;

    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not read the selected image.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
      return;
    }

    if (bytes.length > 10 * 1024 * 1024) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please choose an image smaller than 10 MB.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
      return;
    }

    final fileName = picked.name.trim().isNotEmpty ? picked.name.trim() : 'avatar.jpg';
    final lower = fileName.toLowerCase();
    final mimeType = lower.endsWith('.png')
        ? 'image/png'
        : lower.endsWith('.webp')
            ? 'image/webp'
            : 'image/jpeg';

    setState(() {
      _uploadingAvatar = true;
      _localPreviewBytes = bytes;
    });

    final error = await ref.read(profileNotifierProvider.notifier).uploadAvatar(
          bytes: bytes,
          fileName: fileName,
          mimeType: mimeType,
        );

    if (!mounted) return;
    setState(() {
      _uploadingAvatar = false;
      if (error != null) {
        _localPreviewBytes = null;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? 'Profile photo updated successfully!'),
        backgroundColor: error == null ? AppColors.success : AppColors.error,
      ),
    );
  }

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
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.sheetRadius),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 12,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: AppTokens.borderMedium,
                          borderRadius:
                              BorderRadius.circular(AppTokens.radiusFull),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Edit Profile Details',
                            style: TextStyle(
                              fontFamily: AppTypography.fontFamily,
                              fontFamilyFallback:
                                  AppTypography.fontFamilyFallback,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppTokens.navyDark,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 22),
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

  Widget _buildAvatarInner() {
    final initial = Text(
      profile.name.isNotEmpty ? profile.name.substring(0, 1).toUpperCase() : 'O',
      style: const TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        color: AppColors.primary,
      ),
    );
    if (_localPreviewBytes != null) {
      return ClipOval(
        child: Image.memory(
          _localPreviewBytes!,
          width: 68,
          height: 68,
          fit: BoxFit.cover,
        ),
      );
    }
    final url = profile.avatarUrl?.trim();
    if (url != null && url.startsWith('http')) {
      return ClipOval(
        child: Image.network(
          url,
          width: 68,
          height: 68,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => initial,
        ),
      );
    }
    return initial;
  }

  @override
  Widget build(BuildContext context) {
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
                // Avatar with Camera Overlay (tappable for live R2 profile photo upload)
                GestureDetector(
                  key: const Key('btn_profile_avatar_upload'),
                  onTap: _uploadingAvatar ? null : _pickAndUploadAvatar,
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: AppColors.primaryLight,
                        child: _buildAvatarInner(),
                      ),
                      if (_uploadingAvatar)
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.45),
                              shape: BoxShape.circle,
                            ),
                            child: const Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              ),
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
                        'Profile Details',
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
                _buildInfoTile('Full Name', profile.name, Icons.person_outline),
                const Divider(height: 12, color: Color(0xFFF1F5F9)),
                _buildInfoTile(
                  'Phone Number',
                  (profile.phone?.trim().isNotEmpty ?? false)
                      ? profile.phone!.trim()
                      : 'Not provided',
                  Icons.phone_outlined,
                ),
                const Divider(height: 12, color: Color(0xFFF1F5F9)),
                _buildInfoTile(
                  'Email Address',
                  profile.email,
                  Icons.mail_outline,
                ),
                const Divider(height: 12, color: Color(0xFFF1F5F9)),
                _buildInfoTile(
                  'Residential Address',
                  (profile.district?.trim().isNotEmpty ?? false)
                      ? profile.district!.trim()
                      : 'Not provided',
                  Icons.location_on_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. Language Selection Card (matches prototype 103932 & 103935)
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
                const Text(
                  'Language',
                  style: TextStyle(
                    fontSize: AppTypography.fontSizeCardTitle,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Switch language for critical owner journeys and labels.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildLanguagePill(
                      ref: ref,
                      code: 'en',
                      title: 'English',
                      isSelected: currentLocale == 'en',
                    ),
                    _buildLanguagePill(
                      ref: ref,
                      code: 'ta',
                      title: 'தமிழ்',
                      isSelected: currentLocale == 'ta',
                    ),
                    _buildLanguagePill(
                      ref: ref,
                      code: 'si',
                      title: 'සිංහල',
                      isSelected: currentLocale == 'si',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3b. Account Security & Lifecycle Card (Change Password / Deactivate Account)
          Container(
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
            child: Material(
              type: MaterialType.transparency,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                ListTile(
                  key: const Key('btn_profile_change_password'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFF7ED),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_reset_rounded,
                      color: AppColors.primaryDark,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Change Password',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                  subtitle: const Text(
                    'Update password & sign out other devices',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                  onTap: () => _showChangePasswordSheet(context),
                ),
                const Divider(height: 1, indent: 72, endIndent: 16),
                ListTile(
                  key: const Key('btn_profile_deactivate_account'),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFEF2F2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_off_rounded,
                      color: AppColors.error,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Deactivate Account',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.error,
                    ),
                  ),
                  subtitle: const Text(
                    'Deactivate account when no active project is in progress',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.error),
                  onTap: () => _showDeactivateAccountSheet(context),
                ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 4. Help & Customer Support Card (matches prototype 103932 & 103935)
          Container(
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
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _showSupportSheet(context),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: const BoxDecoration(
                          color: AppColors.infoLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.help_outline_rounded,
                          color: AppColors.info,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Help & Customer Support',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Contact BuildZync client dispute & support desk',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 4b. App Updates Card (Check & install anytime, even after "Later")
          Builder(
            builder: (context) {
              final pendingUpdate = ref.watch(availableAppUpdateProvider);
              final hasUpdate = pendingUpdate != null;
              final versionSubtitle = hasUpdate
                  ? 'New v${pendingUpdate.versionName} (${pendingUpdate.sizeMb.toStringAsFixed(1)} MB) ready to install'
                  : _installedVersion != null
                      ? 'Installed v${_installedVersion!.versionName} (Build ${_installedVersion!.versionCode}) · Tap to check'
                      : 'Check if a newer BuildZync version is available';

              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: hasUpdate ? AppColors.primary : AppColors.cardBorder,
                    width: hasUpdate ? 1.5 : 1,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x06000000),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const Key('btn_profile_check_updates'),
                    borderRadius: BorderRadius.circular(18),
                    onTap: _checkingUpdate ? null : _handleCheckForUpdates,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: hasUpdate
                                  ? AppColors.primaryLight
                                  : const Color(0xFFF1F5F9),
                              shape: BoxShape.circle,
                            ),
                            child: _checkingUpdate
                                ? const Padding(
                                    padding: EdgeInsets.all(10),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: AppColors.primary,
                                    ),
                                  )
                                : Icon(
                                    Icons.system_update_rounded,
                                    color: hasUpdate
                                        ? AppColors.primary
                                        : AppColors.navy,
                                    size: 22,
                                  ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Flexible(
                                      child: Text(
                                        'App Updates',
                                        style: TextStyle(
                                          fontFamily: AppTypography.fontFamily,
                                          fontFamilyFallback:
                                              AppTypography.fontFamilyFallback,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: AppTokens.navyDark,
                                        ),
                                      ),
                                    ),
                                    if (hasUpdate) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTokens.accentOrange,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: const Text(
                                          'NEW',
                                          style: TextStyle(
                                            fontFamily:
                                                AppTypography.fontFamily,
                                            fontFamilyFallback: AppTypography
                                                .fontFamilyFallback,
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _checkingUpdate
                                      ? 'Checking for updates...'
                                      : versionSubtitle,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: hasUpdate
                                        ? AppColors.primaryDark
                                        : AppColors.textSecondary,
                                    fontWeight: hasUpdate
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),

          // 5. Sign Out Button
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

  void _showChangePasswordSheet(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final currentPwController = TextEditingController();
    final newPwController = TextEditingController();
    final confirmPwController = TextEditingController();
    bool busy = false;
    String? sheetError;
    var obscureCurrent = true;
    var obscureNew = true;
    var obscureConfirm = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 24 + bottomInset),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Change Password',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.navy,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: busy ? null : () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Updating your password signs out all other active devices.',
                    style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  if (sheetError != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Text(
                        sheetError!,
                        style: const TextStyle(fontSize: 12.5, color: AppColors.error),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: currentPwController,
                    enabled: !busy,
                    obscureText: obscureCurrent,
                    decoration: InputDecoration(
                      labelText: 'Current Password (blank if Google-only)',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscureCurrent
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: AppColors.textMuted,
                          size: 20,
                        ),
                        onPressed: busy
                            ? null
                            : () => setSheetState(
                                  () => obscureCurrent = !obscureCurrent,
                                ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: newPwController,
                    enabled: !busy,
                    obscureText: obscureNew,
                    decoration: InputDecoration(
                      labelText: 'New Password (min 8 characters)',
                      prefixIcon: const Icon(Icons.lock_reset_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscureNew
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: AppColors.textMuted,
                          size: 20,
                        ),
                        onPressed: busy
                            ? null
                            : () => setSheetState(() => obscureNew = !obscureNew),
                      ),
                    ),
                    validator: (val) {
                      if ((val ?? '').length < 8) {
                        return 'Password must be at least 8 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: confirmPwController,
                    enabled: !busy,
                    obscureText: obscureConfirm,
                    decoration: InputDecoration(
                      labelText: 'Confirm New Password',
                      prefixIcon: const Icon(Icons.check_circle_outline_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscureConfirm
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: AppColors.textMuted,
                          size: 20,
                        ),
                        onPressed: busy
                            ? null
                            : () => setSheetState(
                                  () => obscureConfirm = !obscureConfirm,
                                ),
                      ),
                    ),
                    validator: (val) {
                      if (val != newPwController.text) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),
                  BuildZyncButton(
                    text: busy ? 'Updating...' : 'Update Password',
                    onPressed: busy
                        ? null
                        : () async {
                            if (!(formKey.currentState?.validate() ?? false)) return;
                            setSheetState(() {
                              busy = true;
                              sheetError = null;
                            });
                            final err = await ref
                                .read(profileNotifierProvider.notifier)
                                .changePassword(
                                  currentPassword: currentPwController.text,
                                  newPassword: newPwController.text,
                                );
                            if (!ctx.mounted) return;
                            if (err != null) {
                              setSheetState(() {
                                busy = false;
                                sheetError = err;
                              });
                              return;
                            }
                            Navigator.of(ctx).pop();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Password updated successfully.'),
                                  backgroundColor: AppColors.success,
                                ),
                              );
                            }
                          },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showDeactivateAccountSheet(BuildContext context) {
    final passwordController = TextEditingController();
    final confirmTextController = TextEditingController();
    bool busy = false;
    String? sheetError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 24 + bottomInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Deactivate Account',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.error,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: busy ? null : () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Deactivating your account signs you out across all devices and blocks sign-in while preserving project records. Deactivation is blocked if you have an active project in progress.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.4),
                ),
                const SizedBox(height: 14),
                if (sheetError != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Text(
                      sheetError!,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.error),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: passwordController,
                  enabled: !busy,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current Password (blank if Google-only)',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmTextController,
                  enabled: !busy,
                  decoration: const InputDecoration(
                    labelText: 'Or type DEACTIVATE (for Google-only accounts)',
                    hintText: 'DEACTIVATE',
                    prefixIcon: Icon(Icons.warning_amber_rounded),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.error,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: busy
                        ? null
                        : () async {
                            final pw = passwordController.text;
                            final txt = confirmTextController.text.trim();
                            if (pw.isEmpty && txt.toUpperCase() != 'DEACTIVATE') {
                              setSheetState(() {
                                sheetError =
                                    'Enter your password (or type DEACTIVATE if you signed in with Google).';
                              });
                              return;
                            }
                            setSheetState(() {
                              busy = true;
                              sheetError = null;
                            });
                            final authNotifier = ref.read(authNotifierProvider.notifier);
                            final router = GoRouter.maybeOf(context);
                            final err = await ref
                                .read(profileNotifierProvider.notifier)
                                .deactivateAccount(
                                  currentPassword: pw,
                                  confirmationText: txt,
                                );
                            if (!ctx.mounted) return;
                            if (err != null) {
                              setSheetState(() {
                                busy = false;
                                sheetError = err;
                              });
                              return;
                            }
                            Navigator.of(ctx).pop();
                            await authNotifier.signOut();
                            if (context.mounted) {
                              router?.go(RoutePaths.auth);
                            }
                          },
                    child: Text(
                      busy ? 'Deactivating Account...' : 'Deactivate Account',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showSupportSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.sheetRadius),
        ),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: AppTokens.borderMedium,
                  borderRadius: BorderRadius.circular(AppTokens.radiusFull),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Help & Customer Support',
                    style: TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontFamilyFallback: AppTypography.fontFamilyFallback,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTokens.navyDark,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 22),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Reach the BuildZync Project Owner Support & Dispute Resolution Desk for tender, agreement, or milestone claim assistance.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            _buildInfoTile(
              'Support Email',
              'support@buildzync.lk',
              Icons.mail_outline_rounded,
            ),
            _buildInfoTile(
              'Owner Hotline',
              '+94 11 268 4500',
              Icons.phone_in_talk_outlined,
            ),
            _buildInfoTile(
              'Operating Hours',
              'Mon – Sat · 8:30 AM – 6:00 PM (IST)',
              Icons.schedule_rounded,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguagePill({
    required WidgetRef ref,
    required String code,
    required String title,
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
          color: isSelected ? const Color(0xFFFFF4E6) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.cardBorder,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[
              const Icon(
                Icons.check_rounded,
                size: 15,
                color: AppColors.primaryDark,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              title,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: isSelected ? AppColors.primaryDark : AppColors.navy,
              ),
            ),
          ],
        ),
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


}
