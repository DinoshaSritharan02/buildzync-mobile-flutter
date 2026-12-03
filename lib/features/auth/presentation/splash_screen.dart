import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/route_paths.dart';
import '../../../shared/theme/app_colors.dart';
import '../domain/auth_state.dart';
import 'providers/auth_providers.dart';

/// Brand Launch Splash Screen (Logo-Only Minimalist Entry)
/// Displays only the signature BuildZync emblem over a deep architectural
/// midnight-navy backdrop with a smooth, finite loading bar before
/// transitioning into Language Selection (or Home if already signed in).
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({
    super.key,
    this.autoNavigate = true,
    this.duration = const Duration(milliseconds: 1900),
  });

  /// Whether to navigate automatically once the launch animation completes.
  final bool autoNavigate;

  /// Total duration of the finite launch animation.
  final Duration duration;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _glowScale;
  late final Animation<double> _progressValue;
  bool _animationCompleted = false;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOutCubic),
    );

    _logoScale = Tween<double>(begin: 0.86, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.58, curve: Curves.easeOutBack),
      ),
    );

    _glowScale = Tween<double>(begin: 0.78, end: 1.08).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutQuad,
      ),
    );

    _progressValue = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.12, 1.0, curve: Curves.easeInOutCubic),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _animationCompleted = true;
        _tryNavigateAfterLaunch();
      }
    });

    _controller.forward();
  }

  void _tryNavigateAfterLaunch() {
    if (!mounted || _navigated || !widget.autoNavigate || !_animationCompleted) {
      return;
    }

    final authState = ref.read(authNotifierProvider);
    if (authState is AuthAuthenticating) {
      // Wait for restoreSession() state transition (driven via ref.listen in build)
      return;
    }

    final router = GoRouter.maybeOf(context);
    if (router == null) return;

    _navigated = true;
    if (authState is AuthAuthenticated) {
      context.go(RoutePaths.home);
    } else if (authState is AuthOnboardingRequired) {
      context.go(RoutePaths.onboarding);
    } else {
      context.go(RoutePaths.languageSelection);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authNotifierProvider, (previous, next) {
      if (_animationCompleted && !_navigated && next is! AuthAuthenticating) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _tryNavigateAfterLaunch();
        });
      }
    });

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Color(0xFF090F1D),
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFF0B1324),
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Deep architectural midnight-navy gradient canvas
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF0F1B33),
                    Color(0xFF0B1324),
                    Color(0xFF080E1B),
                  ],
                  stops: [0.0, 0.52, 1.0],
                ),
              ),
            ),

            // Subtle architectural blueprint rings & hairline grid (zero text)
            const CustomPaint(
              painter: _SplashArchitecturalRingsPainter(),
            ),

            // Ambient warm orange glow behind the BuildZync emblem
            Center(
              child: AnimatedBuilder(
                animation: _glowScale,
                builder: (context, _) {
                  return Transform.scale(
                    scale: _glowScale.value,
                    child: Container(
                      width: 280,
                      height: 280,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.primary.withValues(alpha: 0.16),
                            const Color(0xFF38BDF8).withValues(alpha: 0.05),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.48, 1.0],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Centered Logo-Only Stage + Minimal Loading Progress Bar
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 40),
                child: Column(
                  children: [
                    const Spacer(flex: 5),

                    // Animated BuildZync Logo Emblem (Logo Only)
                    FadeTransition(
                      opacity: _logoOpacity,
                      child: ScaleTransition(
                        scale: _logoScale,
                        child: Container(
                          key: const Key('splash_logo_container'),
                          constraints: const BoxConstraints(maxWidth: 250),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 28,
                            vertical: 24,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF131F36).withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(32),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.09),
                              width: 1.1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.42),
                                blurRadius: 36,
                                offset: const Offset(0, 18),
                              ),
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.10),
                                blurRadius: 28,
                                spreadRadius: -4,
                              ),
                            ],
                          ),
                          child: Image.asset(
                            'assets/brand/buildzync_logo.png',
                            key: const Key('splash_logo'),
                            width: 194,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                            semanticLabel: 'BuildZync',
                            errorBuilder: (context, error, stackTrace) =>
                                const SizedBox(
                                  width: 96,
                                  height: 96,
                                  child: Icon(
                                    Icons.architecture_rounded,
                                    size: 64,
                                    color: AppColors.primary,
                                  ),
                                ),
                          ),
                        ),
                      ),
                    ),

                    const Spacer(flex: 4),

                    // Minimalist glowing progress track (strictly non-textual)
                    FadeTransition(
                      opacity: _logoOpacity,
                      child: SizedBox(
                        key: const Key('splash_loading_bar'),
                        width: 132,
                        child: AnimatedBuilder(
                          animation: _progressValue,
                          builder: (context, _) {
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: SizedBox(
                                height: 3.5,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    ColoredBox(
                                      color: Colors.white.withValues(alpha: 0.10),
                                    ),
                                    FractionallySizedBox(
                                      alignment: Alignment.centerLeft,
                                      widthFactor: _progressValue.value.clamp(
                                        0.04,
                                        1.0,
                                      ),
                                      child: const DecoratedBox(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.all(
                                            Radius.circular(99),
                                          ),
                                          gradient: LinearGradient(
                                            colors: [
                                              Color(0xFFFF9E3D),
                                              AppColors.primary,
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashArchitecturalRingsPainter extends CustomPainter {
  const _SplashArchitecturalRingsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.47);
    final shortest = math.min(size.width, size.height);

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = Colors.white.withValues(alpha: 0.035);

    canvas.drawCircle(center, shortest * 0.34, ringPaint);
    canvas.drawCircle(center, shortest * 0.48, ringPaint);

    final accentArcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.primary.withValues(alpha: 0.14);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: shortest * 0.41),
      -math.pi * 0.78,
      math.pi * 0.44,
      false,
      accentArcPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: shortest * 0.41),
      math.pi * 0.22,
      math.pi * 0.44,
      false,
      accentArcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
