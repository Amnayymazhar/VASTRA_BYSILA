import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/preferences/onboarding_preferences.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/widgets/app_button.dart';
import 'package:vastra_bysila/core/widgets/demo_image.dart';
import 'package:vastra_bysila/core/content/editorial_assets.dart';
import 'package:vastra_bysila/shared/models/product.dart';

class _FloatingChip {
  const _FloatingChip({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.silhouette,
    required this.imageAsset,
    required this.chips,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final GarmentSilhouette silhouette;
  final String imageAsset;
  final List<_FloatingChip> chips;
}

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final PageController _controller = PageController();
  double _pageOffset = 0;
  int _currentIndex = 0;
  bool _finishing = false;

  // Getter (not `static final`) so hot reload never hands new code a stale
  // slide object built with the old field layout — that was the
  // "Null is not a subtype of List<_FloatingChip>" crash after editing.
  static List<_OnboardingSlide> get _slides => [
    _OnboardingSlide(
      eyebrow: 'New Season',
      title: 'Tailored silhouettes, printed to order',
      subtitle:
          'Browse studio-grade essentials and tell us what to print, where, and in which size.',
      silhouette: GarmentSilhouette.jacket,
      imageAsset: EditorialAssets.blazer,
      chips: const [
        _FloatingChip(
          icon: Icons.edit_note_rounded,
          label: 'Custom requests',
        ),
        _FloatingChip(
          icon: Icons.design_services_outlined,
          label: 'Print & placement',
        ),
      ],
    ),
    _OnboardingSlide(
      eyebrow: 'Custom Studio',
      title: 'Attach your reference artwork',
      subtitle:
          'Upload a crest, sketch, or placement note so our studio gets every detail right.',
      silhouette: GarmentSilhouette.tee,
      imageAsset: EditorialAssets.sweater,
      chips: const [
        _FloatingChip(icon: Icons.image_outlined, label: 'Your artwork'),
        _FloatingChip(icon: Icons.draw_outlined, label: 'Placement notes'),
      ],
    ),
    _OnboardingSlide(
      eyebrow: 'Order Updates',
      title: 'Follow your request with the studio',
      subtitle:
          'Check your request status in My Orders as the claustudio updates it.',
      silhouette: GarmentSilhouette.hoodie,
      imageAsset: EditorialAssets.hoodie,
      chips: const [
        _FloatingChip(
          icon: Icons.local_shipping_outlined,
          label: 'Status updates',
        ),
        _FloatingChip(
          icon: Icons.verified_outlined,
          label: 'Studio managed',
        ),
      ],
    ),
  ];

  bool get _animationsEnabled =>
      !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      if (_controller.hasClients) {
        setState(() => _pageOffset = _controller.page ?? 0);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentIndex < _slides.length - 1) {
      _controller.nextPage(
        duration: _animationsEnabled
            ? const Duration(milliseconds: 520)
            : Duration.zero,
        curve: Curves.easeOutBack,
      );
    } else {
      unawaited(_completeOnboarding());
    }
  }

  Future<void> _completeOnboarding() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    try {
      await ref
          .read(onboardingPreferencesProvider)
          .markOnboardingCompleted();
      if (mounted) context.go(AppRoutes.buyerCatalog);
    } catch (error) {
      if (!mounted) return;
      setState(() => _finishing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save onboarding status: $error')),
      );
    }
  }

  void _back() {
    if (_currentIndex > 0) {
      _controller.previousPage(
        duration: _animationsEnabled
            ? const Duration(milliseconds: 520)
            : Duration.zero,
        curve: Curves.easeOutBack,
      );
    }
  }

  /// Soft backdrop colour that blends continuously between slides while
  /// swiping, so the whole screen feels alive instead of cutting colour.
  Color _backdropColor(AppTokens tokens) {
    final palette = <Color>[
      tokens.bannerWarm,
      tokens.statusProgressBg,
      tokens.statusReadyBg,
    ];
    if (!_animationsEnabled) return palette[_currentIndex];
    final page = _pageOffset.clamp(0, _slides.length - 1).toDouble();
    final from = page.floor();
    final to = math.min(from + 1, palette.length - 1);
    final t = page - from;
    return Color.lerp(palette[from], palette[to], t) ?? palette[from];
  }

  Widget _maybeAnimate(Widget child, Widget Function(Widget) animation) {
    return _animationsEnabled ? animation(child) : child;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isLast = _currentIndex == _slides.length - 1;
    final backdrop = _backdropColor(tokens);

    return Scaffold(
      backgroundColor: tokens.background,
      body: AnimatedContainer(
        duration: _animationsEnabled ? AppMotion.medium : Duration.zero,
        curve: AppMotion.easeOut,
        color: backdrop,
        child: Stack(
          children: [
            // Playful drifting blobs behind everything.
            _buildBlobs(tokens),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Column(
                  children: [
                    _buildHeader(tokens),
                    Expanded(
                      child: PageView.builder(
                        controller: _controller,
                        itemCount: _slides.length,
                        onPageChanged: (index) =>
                            setState(() => _currentIndex = index),
                        itemBuilder: (context, index) =>
                            _buildSlide(context, index),
                      ),
                    ),
                    _buildFooter(tokens, isLast),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlobs(AppTokens tokens) {
    // Blobs drift opposite the swipe so the background has depth.
    final drift = _pageOffset * 26;
    return Stack(
      children: [
        Positioned(
          top: -70 - drift * 0.4,
          right: -60 + drift,
          child: _blob(210, tokens.detailBackdrop.withValues(alpha: 0.2)),
        ),
        Positioned(
          bottom: -90 + drift * 0.6,
          left: -70 - drift * 0.5,
          child: _blob(190, tokens.surface.withValues(alpha: 0.55)),
        ),
        Positioned(
          top: 130 + drift * 0.8,
          left: 26 - drift * 0.4,
          child: _blob(26, tokens.surface.withValues(alpha: 0.9)),
        ),
        Positioned(
          top: 240 - drift * 0.7,
          right: 44 + drift * 0.3,
          child: _blob(14, tokens.ratingStar.withValues(alpha: 0.55)),
        ),
      ],
    );
  }

  Widget _blob(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _buildHeader(AppTokens tokens) {
    final header = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text('vastra', style: context.textTheme.titleLarge),
            const SizedBox(width: 6),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: tokens.ratingStar,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
        Container(
          decoration: BoxDecoration(
            color: tokens.surface.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            border: Border.all(color: tokens.border),
          ),
          child: TextButton(
            onPressed: _finishing ? null : () => unawaited(_completeOnboarding()),
            style: TextButton.styleFrom(
              minimumSize: const Size(
                AppSpacing.minTouchTarget,
                AppSpacing.minTouchTarget,
              ),
              foregroundColor: tokens.inkMuted,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            ),
            child: const Text('Skip'),
          ),
        ),
      ],
    );

    return _maybeAnimate(
      header,
      (child) => child
          .animate()
          .fadeIn(duration: AppMotion.medium, curve: AppMotion.easeOut)
          .slideY(begin: -0.4, duration: AppMotion.medium),
    );
  }

  Widget _buildSlide(BuildContext context, int index) {
    final slide = _slides[index];
    // -1 (page fully left) … 0 (centred) … 1 (page fully right).
    final delta = (index - _pageOffset).clamp(-1.0, 1.0);
    final distance = delta.abs();

    return LayoutBuilder(
      builder: (context, constraints) {
        final imageHeight =
            (constraints.maxHeight * 0.52).clamp(170.0, 300.0).toDouble();
        final cardWidth = imageHeight * 0.76;

        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildHero(index, slide, delta, distance, imageHeight, cardWidth),
                const SizedBox(height: AppSpacing.lg),
                _buildText(slide, delta),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHero(
    int index,
    _OnboardingSlide slide,
    double delta,
    double distance,
    double imageHeight,
    double cardWidth,
  ) {
    final tokens = context.tokens;
    final prev = index > 0 ? _slides[index - 1] : null;
    final next = index < _slides.length - 1 ? _slides[index + 1] : null;

    Widget sideCard(_OnboardingSlide? s, bool isLeft) {
      if (s == null) return const SizedBox.shrink();
      final peek = cardWidth * 0.36;
      return Positioned(
        left: isLeft ? -peek : null,
        right: isLeft ? null : -peek,
        top: imageHeight * 0.07,
        child: Opacity(
          opacity: (1 - distance * 0.45).clamp(0.25, 1.0),
          child: Transform.rotate(
            angle: (isLeft ? -1 : 1) * (0.14 + distance * 0.05),
            child: DemoImage(
              silhouette: s.silhouette,
              imageAsset: s.imageAsset,
              width: cardWidth * 0.84,
              height: imageHeight * 0.84,
              radius: AppSpacing.radiusLg,
              backgroundColor: tokens.surface,
            ),
          ),
        ),
      );
    }

    final hero = Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        sideCard(prev, true),
        sideCard(next, false),
        // Main garment card: tilts, settles and scales as you swipe.
        Transform.translate(
          offset: Offset(delta * 22, -distance * 8),
          child: Transform.rotate(
            angle: delta * 0.055,
            child: Transform.scale(
              scale: 1 - distance * 0.07,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSheet),
                  boxShadow: [
                    BoxShadow(
                      color: tokens.ink.withValues(alpha: 0.22),
                      blurRadius: 36,
                      offset: const Offset(0, 20),
                    ),
                    BoxShadow(
                      color: tokens.detailBackdrop.withValues(alpha: 0.35),
                      blurRadius: 60,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: DemoImage(
                  silhouette: slide.silhouette,
                  imageAsset: slide.imageAsset,
                  width: cardWidth,
                  height: imageHeight,
                  radius: AppSpacing.radiusSheet,
                  backgroundColor: tokens.bannerWarm,
                ),
              ),
            ),
          ),
        ),
        // Floating feature chips — they bob as the page settles.
        ...List.generate(slide.chips.length, (i) {
          final chip = slide.chips[i];
          final bob = _animationsEnabled
              ? math.sin((_pageOffset + i * 0.7) * math.pi) * 6
              : 0.0;
          final fromLeft = i.isEven;
          return Positioned(
            left: fromLeft ? -14 : null,
            right: fromLeft ? null : -14,
            top: i == 0 ? imageHeight * 0.16 : imageHeight * 0.68,
            child: Transform.translate(
              offset: Offset(delta * (fromLeft ? -16 : 16), bob + delta * -10),
              child: Transform.rotate(
                angle: (fromLeft ? -1 : 1) * 0.06 + delta * 0.04,
                child: _chipBubble(chip),
              ),
            ),
          );
        }),
      ],
    );

    return _maybeAnimate(
      hero,
      (child) => child
          .animate()
          .fadeIn(duration: AppMotion.slow, curve: AppMotion.easeOut)
          .scale(
            begin: const Offset(0.9, 0.9),
            end: const Offset(1, 1),
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeOutBack,
          )
          .rotate(begin: -0.03, end: 0, duration: AppMotion.slow),
    );
  }

  Widget _chipBubble(_FloatingChip chip) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: tokens.border),
        boxShadow: [
          BoxShadow(
            color: tokens.ink.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(chip.icon, size: 16, color: tokens.ink),
          const SizedBox(width: AppSpacing.xxs + 2),
          Text(
            chip.label,
            style: context.textTheme.labelMedium?.copyWith(
              color: tokens.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildText(_OnboardingSlide slide, double delta) {
    final tokens = context.tokens;
    final column = Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xxs + 2,
            ),
            decoration: BoxDecoration(
              color: tokens.ink,
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 13,
                  color: tokens.onAccent,
                ),
                const SizedBox(width: AppSpacing.xxs + 2),
                Text(
                  slide.eyebrow.toUpperCase(),
                  style: context.textTheme.labelMedium?.copyWith(
                    color: tokens.onAccent,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            slide.title,
            style: context.textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            slide.subtitle,
            style: context.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );

    // Text drifts/fades with the swipe, then staggers in on arrival.
    final drifted = Opacity(
      opacity: (1 - delta.abs() * 0.55).clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(delta * 18, delta.abs() * 10),
        child: column,
      ),
    );

    return _maybeAnimate(
      drifted,
      (child) => child
          .animate()
          .fadeIn(
            delay: const Duration(milliseconds: 120),
            duration: AppMotion.slow,
            curve: AppMotion.easeOut,
          )
          .slideY(
            begin: 0.25,
            duration: const Duration(milliseconds: 550),
            curve: Curves.easeOutBack,
          ),
    );
  }

  Widget _buildFooter(AppTokens tokens, bool isLast) {
    final footer = Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ...List.generate(_slides.length, (index) {
              // Each pill stretches toward the live scroll position,
              // springing back as the page settles.
              final active = index == _currentIndex;
              final glow = active
                  ? (1 - (_pageOffset - index).abs()).clamp(0.0, 1.0)
                  : 0.0;
              return AnimatedContainer(
                duration: _animationsEnabled
                    ? const Duration(milliseconds: 420)
                    : Duration.zero,
                curve: Curves.easeOutBack,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: active ? 30 + glow * 6 : 10,
                height: 10,
                decoration: BoxDecoration(
                  color: active ? tokens.ink : tokens.surface,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  border: active
                      ? null
                      : Border.all(color: tokens.border),
                ),
              );
            }),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '0${_currentIndex + 1} / 0${_slides.length}',
              style: context.textTheme.labelMedium?.copyWith(
                color: tokens.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            AnimatedSize(
              duration: _animationsEnabled
                  ? AppMotion.medium
                  : Duration.zero,
              curve: Curves.easeOutBack,
              child: _currentIndex > 0
                  ? Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: Material(
                        color: tokens.surface.withValues(alpha: 0.9),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusPill,
                          ),
                          side: BorderSide(color: tokens.border),
                        ),
                        child: InkWell(
                          onTap: _back,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusPill,
                          ),
                          child: const SizedBox(
                            width: AppSpacing.minTouchTarget,
                            height: AppSpacing.minTouchTarget,
                            child: Icon(Icons.arrow_back_rounded, size: 20),
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: _animationsEnabled ? AppMotion.medium : Duration.zero,
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: animation,
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: AppButton(
                  key: ValueKey(isLast),
                  label: isLast ? 'Get Started' : 'Continue',
                  icon: isLast ? Icons.auto_awesome_rounded : null,
                  onPressed: _next,
                ),
              ),
            ),
          ],
        ),
      ],
    );

    return _maybeAnimate(
      footer,
      (child) => child
          .animate()
          .fadeIn(
            delay: const Duration(milliseconds: 200),
            duration: AppMotion.slow,
            curve: AppMotion.easeOut,
          )
          .slideY(begin: 0.3, duration: AppMotion.slow),
    );
  }
}
