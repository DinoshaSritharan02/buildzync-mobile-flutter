import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';
import '../../../shared/widgets/app_background.dart';
import '../../../shared/widgets/buildzync_button.dart';
import '../../../shared/widgets/google_sign_in_button.dart';
import '../domain/auth_state.dart';
import 'providers/auth_providers.dart';

/// Owner Onboarding Screen (OWN-SCR-003 / /onboarding)
/// Collects mandatory Sri Lankan Owner profile details for Google-authenticated Owners
/// per BZ-CONTRACT-AUTH-001 and API v2.4, styled strictly to match Project Owner Prototype.
class OwnerOnboardingScreen extends ConsumerStatefulWidget {
  const OwnerOnboardingScreen({super.key});

  static const List<String> sriLankaDistricts = [
    'Ampara',
    'Anuradhapura',
    'Badulla',
    'Batticaloa',
    'Colombo',
    'Galle',
    'Gampaha',
    'Hambantota',
    'Jaffna',
    'Kalutara',
    'Kandy',
    'Kegalle',
    'Kilinochchi',
    'Kurunegala',
    'Mannar',
    'Matale',
    'Matara',
    'Monaragala',
    'Mullaitivu',
    'Nuwara Eliya',
    'Polonnaruwa',
    'Puttalam',
    'Ratnapura',
    'Trincomalee',
    'Vavuniya',
  ];

  @override
  ConsumerState<OwnerOnboardingScreen> createState() =>
      _OwnerOnboardingScreenState();
}

class _OwnerOnboardingScreenState extends ConsumerState<OwnerOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _selectedDistrict = 'Colombo';
  String _selectedLanguage = 'en';
  bool _consentAgreed = false;
  bool _hasConsentError = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    final authState = ref.read(authNotifierProvider);
    String initialName = '';
    if (authState is AuthOnboardingRequired) {
      initialName = authState.ticket.suggestedName ?? '';
    }
    _nameController = TextEditingController(text: initialName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submitOnboarding() {
    FocusScope.of(context).unfocus();
    final isFormValid = _formKey.currentState?.validate() ?? false;
    setState(() {
      _hasConsentError = !_consentAgreed;
    });

    if (!isFormValid || !_consentAgreed) {
      return;
    }

    final authState = ref.read(authNotifierProvider);
    if (authState is AuthOnboardingRequired) {
      final password = _passwordController.text.trim();
      ref.read(authNotifierProvider.notifier).submitOnboarding(
            ticketId: authState.ticket.ticketId,
            fullName: _nameController.text.trim(),
            phoneNumber: _phoneController.text.trim(),
            district: _selectedDistrict ?? 'Colombo',
            consentVersion: 'v1.0',
            preferredLanguage: _selectedLanguage,
            password: password.isEmpty ? null : password,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final isLoading = authState.isAuthenticating;

    String email = 'user@example.com';
    if (authState is AuthOnboardingRequired) {
      email = authState.ticket.email;
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.navy,
          elevation: 0,
          automaticallyImplyLeading: false,
          title: Row(
            children: [
              Image.asset(
                'assets/brand/buildzync_logo.png',
                height: 30,
                cacheHeight: 90,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Text(
                  'BuildZync',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Complete Profile',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: AppTypography.fontSizeButton,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          centerTitle: false,
          titleSpacing: 16,
        ),
        body: AppBackground(
          blueprintOpacity: 0.08,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Card Container
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.cardBorder,
                            width: 1.2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0C000000),
                              blurRadius: 18,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(24),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Step & Portal Tag
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'STEP 1 OF 1: OWNER IDENTITY',
                                    style: TextStyle(
                                      color: AppColors.primary,
                                      fontSize: AppTypography.fontSizeBadge,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),

                              const Text(
                                'Welcome to BuildZync!',
                                style: TextStyle(
                                  fontSize: AppTypography.fontSizeMainHeading,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Please provide your legal contact details for construction contracts, tenders, and official digital sign-offs.',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: AppTypography.fontSizeSecondaryBody,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Verified Google Account Banner
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppColors.cardBorder,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const GoogleLogoWidget(size: 24),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'Verified Google Identity',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: AppTypography.fontSizeCaption,
                                              color: AppColors.success,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            email,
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
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppColors.success,
                                      size: 20,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Full Name Field
                              TextFormField(
                                key: const Key('input_onboarding_name'),
                                controller: _nameController,
                                textCapitalization: TextCapitalization.words,
                                decoration: InputDecoration(
                                  labelText: 'Full Name *',
                                  hintText: 'e.g. Charan Perera',
                                  prefixIcon: const Icon(
                                    Icons.person_outline_rounded,
                                    color: AppColors.textMuted,
                                    size: 20,
                                  ),
                                  filled: true,
                                  fillColor: const Color(0xFFFAFAFA),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: AppColors.cardBorder,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: AppColors.cardBorder,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: AppColors.primary,
                                      width: 1.8,
                                    ),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Full Name is required';
                                  }
                                  if (value.trim().length < 3) {
                                    return 'Full Name must be at least 3 characters';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),

                              // Phone Number Field
                              TextFormField(
                                key: const Key('input_onboarding_phone'),
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                decoration: InputDecoration(
                                  labelText: 'Mobile Phone Number *',
                                  hintText: '07X XXXXXXX or +947XXXXXXXX',
                                  prefixIcon: const Icon(
                                    Icons.phone_android_rounded,
                                    color: AppColors.textMuted,
                                    size: 20,
                                  ),
                                  filled: true,
                                  fillColor: const Color(0xFFFAFAFA),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: AppColors.cardBorder,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: AppColors.cardBorder,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: AppColors.primary,
                                      width: 1.8,
                                    ),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Mobile phone number is required';
                                  }
                                  final clean =
                                      value.replaceAll(RegExp(r'[\s\-]'), '');
                                  final sriLankaPhoneRegex =
                                      RegExp(r'^(\+94|0)?7[0-9]{8}$');
                                  if (!sriLankaPhoneRegex.hasMatch(clean)) {
                                    return 'Please enter a valid Sri Lankan mobile number (e.g. +94771234567)';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),

                              // District Dropdown
                              DropdownButtonFormField<String>(
                                key: const Key('dropdown_onboarding_district'),
                                initialValue: _selectedDistrict,
                                decoration: InputDecoration(
                                  labelText: 'Construction District *',
                                  prefixIcon: const Icon(
                                    Icons.location_on_outlined,
                                    color: AppColors.textMuted,
                                    size: 20,
                                  ),
                                  filled: true,
                                  fillColor: const Color(0xFFFAFAFA),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: AppColors.cardBorder,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: AppColors.cardBorder,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: AppColors.primary,
                                      width: 1.8,
                                    ),
                                  ),
                                ),
                                items: OwnerOnboardingScreen.sriLankaDistricts
                                    .map((d) => DropdownMenuItem(
                                          value: d,
                                          child: Text(d),
                                        ))
                                    .toList(),
                                onChanged: (val) {
                                  setState(() {
                                    _selectedDistrict = val;
                                  });
                                },
                                validator: (value) => value == null
                                    ? 'Please select your project district'
                                    : null,
                              ),
                              const SizedBox(height: 18),

                              // Preferred UI Language
                              const Text(
                                'Preferred Language',
                                style: TextStyle(
                                  fontSize: AppTypography.fontSizeFormLabel,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.navy,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  _buildLanguageChip('en', 'English'),
                                  const SizedBox(width: 8),
                                  _buildLanguageChip('ta', 'தமிழ்'),
                                  const SizedBox(width: 8),
                                  _buildLanguageChip('si', 'සිංහල'),
                                ],
                              ),
                              const SizedBox(height: 18),

                              // Optional Password for Email/Password Sign-In
                              TextFormField(
                                key: const Key('input_onboarding_password'),
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                decoration: InputDecoration(
                                  labelText: 'Create Password (Optional)',
                                  hintText: 'Min 8 characters',
                                  helperText:
                                      'Optional — lets you also sign in with email & password later.',
                                  helperMaxLines: 2,
                                  prefixIcon: const Icon(
                                    Icons.lock_outline_rounded,
                                    color: AppColors.textMuted,
                                    size: 20,
                                  ),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      color: AppColors.textMuted,
                                      size: 20,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                                  ),
                                  filled: true,
                                  fillColor: const Color(0xFFFAFAFA),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: AppColors.cardBorder,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: AppColors.cardBorder,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(
                                      color: AppColors.primary,
                                      width: 1.8,
                                    ),
                                  ),
                                ),
                                validator: (value) {
                                  final trimmed = value?.trim() ?? '';
                                  if (trimmed.isNotEmpty && trimmed.length < 8) {
                                    return 'Password must be at least 8 characters';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),

                              // Consent Checkbox
                              InkWell(
                                onTap: () {
                                  setState(() {
                                    _consentAgreed = !_consentAgreed;
                                    if (_consentAgreed) {
                                      _hasConsentError = false;
                                    }
                                  });
                                },
                                borderRadius: BorderRadius.circular(8),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SizedBox(
                                        height: 24,
                                        width: 24,
                                        child: Checkbox(
                                          key: const Key(
                                              'checkbox_onboarding_consent'),
                                          value: _consentAgreed,
                                          activeColor: AppColors.primary,
                                          onChanged: (val) {
                                            setState(() {
                                              _consentAgreed = val ?? false;
                                              if (_consentAgreed) {
                                                _hasConsentError = false;
                                              }
                                            });
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      const Expanded(
                                        child: Text(
                                          'I agree to the BuildZync Terms of Service and Privacy Policy (v1.0), and consent to binding digital contractor agreements.',
                                          style: TextStyle(
                                            fontSize: AppTypography.fontSizeSecondaryBody,
                                            color: AppColors.textSecondary,
                                            height: 1.35,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              if (_hasConsentError) ...[
                                const SizedBox(height: 6),
                                const Text(
                                  'You must agree to the platform terms to continue.',
                                  style: TextStyle(
                                    color: AppColors.error,
                                    fontSize: AppTypography.fontSizeCaption,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 22),

                              // Submit Button
                              BuildZyncButton(
                                key: const Key('btn_onboarding_submit'),
                                text: 'Complete Onboarding',
                                icon: Icons.arrow_forward_rounded,
                                isLoading: isLoading,
                                onPressed:
                                    isLoading ? null : _submitOnboarding,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageChip(String code, String label) {
    final isSelected = _selectedLanguage == code;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedLanguage = code;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFFF7ED) : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.cardBorder,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: AppTypography.fontSizeSecondaryBody,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? AppColors.primary : AppColors.navy,
            ),
          ),
        ),
      ),
    );
  }
}
