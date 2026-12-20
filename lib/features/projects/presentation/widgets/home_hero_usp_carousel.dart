import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../shared/theme/app_colors.dart';

/// Auto-scrolling hero banner carousel for the Project Owner Home Screen.
///
/// Slide 0 is always the personalized "Welcome Back" executive card, followed by
/// the untouched 2:1 USP promotional banner photos in exact lifecycle order:
/// 1. Compare Quotes Smarter with AI
/// 2. Track Every Rupee in Real Time
/// 3. See Real Progress Before You Pay
/// 4. Plan to Handover, All in One App
///
/// - Smoothly auto-scrolls right-to-left every 3 seconds in a continuous loop.
/// - Supports manual horizontal swiping at any time (pauses auto-scroll while
///   touched and resumes cleanly after release).
/// - Pure visual showcase banner (no overlay buttons or tap navigation).
class HomeHeroUspCarousel extends StatefulWidget {
  final Widget welcomeCard;
  final List<String> bannerAssets;
  final Duration autoScrollInterval;

  const HomeHeroUspCarousel({
    super.key,
    required this.welcomeCard,
    this.bannerAssets = defaultUspBannerAssets,
    this.autoScrollInterval = const Duration(seconds: 3),
  });

  static const List<String> defaultUspBannerAssets = <String>[
    'assets/images/usp/usp_1_ai_quotes.jpg',
    'assets/images/usp/usp_2_live_budget.jpg',
    'assets/images/usp/usp_3_site_proof.jpg',
    'assets/images/usp/usp_4_handover.jpg',
  ];

  @override
  State<HomeHeroUspCarousel> createState() => _HomeHeroUspCarouselState();
}

class _HomeHeroUspCarouselState extends State<HomeHeroUspCarousel> {
  static const int _virtualLoopMultiplier = 1000;

  late final PageController _pageController;
  Timer? _autoScrollTimer;
  int _activeIndex = 0;
  bool _userInteracting = false;

  int get _slideCount => 1 + widget.bannerAssets.length;

  @override
  void initState() {
    super.initState();
    final initialVirtualPage = _slideCount * _virtualLoopMultiplier;
    _pageController = PageController(initialPage: initialVirtualPage);
    _startAutoScroll();
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    if (_slideCount <= 1) return;
    _autoScrollTimer = Timer.periodic(widget.autoScrollInterval, (_) {
      if (!mounted || _userInteracting || !_pageController.hasClients) return;
      _pageController.nextPage(
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _pauseAutoScroll() {
    _userInteracting = true;
    _autoScrollTimer?.cancel();
  }

  void _resumeAutoScroll() {
    _userInteracting = false;
    _startAutoScroll();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width - 32;
        // Exact 2:1 aspect ratio matching the 1024x512 USP banners with a safe
        // floor so the Welcome Back card never overflows on compact screens.
        final double cardHeight = (width / 2.0).clamp(176.0, 220.0);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Listener(
              onPointerDown: (_) => _pauseAutoScroll(),
              onPointerUp: (_) => _resumeAutoScroll(),
              onPointerCancel: (_) => _resumeAutoScroll(),
              child: SizedBox(
                height: cardHeight,
                child: PageView.builder(
                  controller: _pageController,
                  physics: const BouncingScrollPhysics(),
                  onPageChanged: (virtualIndex) {
                    final nextIdx = virtualIndex % _slideCount;
                    if (nextIdx != _activeIndex && mounted) {
                      setState(() => _activeIndex = nextIdx);
                    }
                  },
                  itemBuilder: (context, virtualIndex) {
                    final slideIndex = virtualIndex % _slideCount;
                    if (slideIndex == 0) {
                      return widget.welcomeCard;
                    }
                    final assetPath = widget.bannerAssets[slideIndex - 1];
                    return _buildBannerSlide(assetPath);
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_slideCount, (index) {
                final bool isActive = index == _activeIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.symmetric(horizontal: 3.5),
                  width: isActive ? 20 : 6.5,
                  height: 6.5,
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.primary
                        : AppColors.navy.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                );
              }),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBannerSlide(String assetPath) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18.8),
        child: Image.asset(
          assetPath,
          width: double.infinity,
          height: double.infinity,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}
