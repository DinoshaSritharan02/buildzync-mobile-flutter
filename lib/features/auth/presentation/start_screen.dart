import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/route_paths.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_typography.dart';

/// OWN-SCR-001: Brand Splash & Start Screen
/// Deep architectural vector blueprint backdrop, BuildZync emblem, brand pillars,
/// and primary navigation into language selection or welcome flow.
class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D1526),
        body: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/landing_construction_v2.png',
                fit: BoxFit.cover,
                alignment: Alignment.center,
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xC90D1526),
                      Color(0x420D1526),
                      Color(0xD90D1526),
                    ],
                    stops: [0, 0.48, 1],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: CustomPaint(painter: _ArchitecturalBackdropPainter()),
            ),

            // Main balanced layout
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(26, 20, 26, 28),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Top minimal portal pill
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF162033),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.12),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.architecture_rounded,
                                    size: 14,
                                    color: AppColors.primary,
                                  ),
                                  SizedBox(width: 7),
                                  Text(
                                    'PROJECT OWNER PORTAL',
                                    style: TextStyle(
                                      color: Color(0xFFE2E8F0),
                                      fontSize: AppTypography.fontSizeMicro,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Center Hero Block
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Subtle framed emblem stage
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 30,
                                      vertical: 24,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF131D31),
                                      borderRadius: BorderRadius.circular(28),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.08,
                                        ),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.35,
                                          ),
                                          blurRadius: 28,
                                          offset: const Offset(0, 14),
                                        ),
                                      ],
                                    ),
                                    child: Image.asset(
                                      'assets/brand/buildzync_logo.png',
                                      height: 86,
                                      fit: BoxFit.contain,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              const Text(
                                                'BuildZync',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 34,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: -0.5,
                                                ),
                                              ),
                                    ),
                                  ),
                                  const SizedBox(height: 26),

                                  // Tracked brand pillars
                                  Wrap(
                                    alignment: WrapAlignment.center,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 10,
                                    runSpacing: 6,
                                    children: [
                                      _taglineWord('PLAN'),
                                      _orangeDot(),
                                      _taglineWord('BUILD'),
                                      _orangeDot(),
                                      _taglineWord('MANAGE'),
                                    ],
                                  ),
                                  const SizedBox(height: 16),

                                  // Crisp editorial value proposition
                                  const Text(
                                    'Smart construction oversight from first\ntender to verified digital handover.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Color(0xFF94A3B8),
                                      fontSize: AppTypography.fontSizeSecondaryBody,
                                      height: 1.5,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                  const SizedBox(height: 24),

                                  // Capability pills
                                  Wrap(
                                    alignment: WrapAlignment.center,
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      _featurePill(
                                        Icons.verified_outlined,
                                        'Verified Builders',
                                      ),
                                      _featurePill(
                                        Icons.fact_check_outlined,
                                        'Milestone QA',
                                      ),
                                      _featurePill(
                                        Icons.receipt_long_outlined,
                                        'Clear Finance',
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            // Bottom Primary CTA & Footnote
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: double.infinity,
                                  height: 50,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFFFF8A1F),
                                        AppColors.primary,
                                      ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.28,
                                        ),
                                        blurRadius: 16,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () {
                                        context.push(RoutePaths.languageSelection);
                                      },
                                      child: const Center(
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'Get Started',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: AppTypography.fontSizeButton,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 0.2,
                                              ),
                                            ),
                                            SizedBox(width: 8),
                                            Icon(
                                              Icons.arrow_forward_rounded,
                                              color: Colors.white,
                                              size: 18,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'Find verified builders. Build with clarity.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Color(0xFFE2E8F0),
                                    fontSize: AppTypography.fontSizeCaption,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _taglineWord(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: AppTypography.fontSizeNavigation,
        fontWeight: FontWeight.w800,
        letterSpacing: 2.6,
      ),
    );
  }

  static Widget _orangeDot() {
    return Container(
      width: 5,
      height: 5,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
    );
  }

  static Widget _featurePill(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF141F35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFCBD5E1),
              fontSize: AppTypography.fontSizeBadge,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ArchitecturalBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Subtle blueprint coordinate grid
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.025)
      ..strokeWidth = 0.8;

    const step = 36.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Structural corner brackets
    final framePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    const m = 20.0;
    const len = 18.0;
    canvas.drawPath(
      Path()
        ..moveTo(m, size.height * 0.14 + len)
        ..lineTo(m, size.height * 0.14)
        ..lineTo(m + len, size.height * 0.14),
      framePaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - m - len, size.height * 0.14)
        ..lineTo(size.width - m, size.height * 0.14)
        ..lineTo(size.width - m, size.height * 0.14 + len),
      framePaint,
    );

    // Subtle geometric architectural elevation arcs at bottom
    final arcPrimary = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final arcSecondary = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawPath(
      Path()
        ..moveTo(-10, size.height * 0.77)
        ..quadraticBezierTo(
          size.width * 0.5,
          size.height * 0.69,
          size.width + 10,
          size.height * 0.78,
        ),
      arcPrimary,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-10, size.height * 0.82)
        ..quadraticBezierTo(
          size.width * 0.48,
          size.height * 0.74,
          size.width + 10,
          size.height * 0.83,
        ),
      arcSecondary,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
