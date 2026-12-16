 import 'dart:async';
 import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/auth/application/auth_controller.dart';
import 'package:vastra_bysila/core/config/app_config.dart';
import 'package:vastra_bysila/core/preferences/onboarding_preferences.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/widgets/app_button.dart';
import 'package:vastra_bysila/core/widgets/demo_image.dart';
import 'package:vastra_bysila/core/content/editorial_assets.dart';
import 'package:vastra_bysila/shared/models/product.dart';
import 'package:vastra_bysila/shared/models/user.dart';

/// Playful premium splash: a fanned collage of garment polaroid cards
/// springs in, the `vastra` wordmark pops with its dot, and a "stitch"
/// progress bar threads across before handing off to first-run onboarding
/// or the storefront.
///
/// Fully responsive: every size (cards, wordmark, stitch bar, blobs,
/// spacing) is derived from the live screen constraints, and the content
/// sits in a scroll view as a final safety net — so no pixel overflow on
/// any phone size, however small or short.
///
/// Every animation is finite (no repeats) so the screen always settles
/// and navigates cleanly, and all motion freezes under reduced-motion.
class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  bool _splashAnimationComplete = false;
  bool _hasNavigated = false;
  Object? _navigationError;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1950), () {
      if (!mounted) return;
      _splashAnimationComplete = true;
      _continueAfterAuthentication();
    });
  }

  void _continueAfterAuthentication() {
    if (!_splashAnimationComplete || _hasNavigated) return;
    final authState = ref.read(authControllerProvider);
    if (authState.isLoading || authState.hasError) return;

    final user = authState.valueOrNull;
    _hasNavigated = true;
    unawaited(_navigate(user));
  }

  Future<void> _navigate(AppUser? user) async {
    try {
      final hasCompletedOnboarding = await ref
          .read(onboardingPreferencesProvider)
          .hasCompletedOnboarding();
      late final String destination;
      if (!hasCompletedOnboarding) {
        destination = AppRoutes.onboarding;
      } else if (user == null) {
        destination = AppRoutes.buyerCatalog;
      } else if (user.isAdmin) {
        destination = AppRoutes.adminDashboard;
      } else {
        destination = AppRoutes.buyerCatalog;
      }
      if (mounted) context.go(destination);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _navigationError = error;
        _hasNavigated = false;
      });
    }
  }

  bool get _animationsEnabled =>
      !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  Widget _maybeAnimate(Widget child, Widget Function(Widget) animation) {
    return _animationsEnabled ? animation(child) : child;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authControllerProvider, (_, next) {
      if (!next.isLoading && !next.hasError) {
        _continueAfterAuthentication();
      }
    });
    final authState = ref.watch(authControllerProvider);
    if (authState.hasError) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Could not verify your account',
                    style: context.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    authErrorMessage(authState.error!),
                    style: context.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: 'Try again',
                    onPressed: () => ref.invalidate(authControllerProvider),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    if (_navigationError != null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Could not load startup preferences',
                    style: context.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _navigationError.toString(),
                    style: context.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: 'Try again',
                    onPressed: () {
                      setState(() => _navigationError = null);
                      _continueAfterAuthentication();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return _buildSplash(context);
  }

  Widget _buildSplash(BuildContext context) {
    final tokens = context.tokens;

    return Scaffold(
      body: Stack(
        children: [
          // Warm gradient wash.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    tokens.bannerWarm,
                    tokens.background,
                    tokens.statusProgressBg.withValues(alpha: 0.5),
                  ],
                  stops: const [0, 0.6, 1],
                ),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxW = constraints.maxWidth;
                final maxH = constraints.maxHeight;

                // --- Responsive scale -------------------------------------------------
                // Padding shrinks on narrow / short screens.
                final padH = (maxW * 0.06).clamp(16.0, 32.0).toDouble();
                final padV = (maxH * 0.04).clamp(12.0, 32.0).toDouble();
                final usableW = math.max(0.0, maxW - padH * 2);

                // Cards: sized from BOTH the width budget (collage must fit
                // horizontally) and the height budget (collage gets at most
                // ~46% of the screen height). The smaller budget wins, so
                // the collage can never overflow either axis.
                final cardHByWidth = ((usableW / 2.55) - 12) / 0.76;
                final cardHByHeight = maxH * 0.46 - 36;
                final cardH = math
                    .min(cardHByWidth, cardHByHeight)
                    .clamp(70.0, 205.0);
                final cardW = cardH * 0.76;
                final collageW = math.min(usableW, cardW * 2.55 + 12);

                // Wordmark: bounded by width and height.
                final wordmarkFont = math
                    .min(usableW * 0.16, maxH * 0.07)
                    .clamp(28.0, 46.0);

                // Gaps scale with height, floored so rhythm survives.
                final gapAfterCollage = (maxH * 0.035)
                    .clamp(12.0, 32.0)
                    .toDouble();
                final gapBeforeStitch = (maxH * 0.045)
                    .clamp(16.0, 48.0)
                    .toDouble();

                // Blobs scale with width.
                final blobSize = (maxW * 0.55).clamp(120.0, 220.0).toDouble();

                return Stack(
                  children: [
                    // Soft blobs, positioned relative to their own size.
                    Positioned(
                      top: -blobSize * 0.36,
                      right: -blobSize * 0.27,
                      child: _maybeAnimate(
                        _blob(
                          blobSize,
                          tokens.detailBackdrop.withValues(alpha: 0.25),
                        ),
                        (child) => child
                            .animate()
                            .fadeIn(duration: const Duration(milliseconds: 900))
                            .slideX(
                              begin: 0.35,
                              end: 0,
                              duration: const Duration(milliseconds: 900),
                            )
                            .slideY(
                              begin: -0.35,
                              end: 0,
                              duration: const Duration(milliseconds: 900),
                            ),
                      ),
                    ),
                    Positioned(
                      bottom: -blobSize * 0.32,
                      left: -blobSize * 0.32,
                      child: _maybeAnimate(
                        _blob(
                          blobSize * 0.86,
                          tokens.surface.withValues(alpha: 0.65),
                        ),
                        (child) => child
                            .animate()
                            .fadeIn(duration: const Duration(milliseconds: 900))
                            .slideX(
                              begin: -0.35,
                              end: 0,
                              duration: const Duration(milliseconds: 900),
                            )
                            .slideY(
                              begin: 0.35,
                              end: 0,
                              duration: const Duration(milliseconds: 900),
                            ),
                      ),
                    ),
                    // Scroll view = safety net: on very short screens
                    // (landscape, small phones) the column can scroll
                    // instead of overflowing.
                    SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(padH, padV, padH, padV),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(0.0, maxH - padV * 2),
                          maxWidth: usableW,
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildCollage(tokens, collageW, cardW, cardH),
                              SizedBox(height: gapAfterCollage),
                              _buildWordmark(tokens, wordmarkFont),
                              const SizedBox(height: AppSpacing.xs),
                              _buildTagline(tokens, usableW),
                              SizedBox(height: gapBeforeStitch),
                              _buildStitchBar(tokens, usableW),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _blob(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _buildCollage(
    AppTokens tokens,
    double collageW,
    double cardW,
    double cardH,
  ) {
    Widget polaroid({
      required GarmentSilhouette silhouette,
      required String imageAsset,
      required double angle,
    }) {
      return Transform.rotate(
        angle: angle,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg + 4),
            border: Border.all(color: tokens.border),
            boxShadow: [
              BoxShadow(
                color: tokens.ink.withValues(alpha: 0.16),
                blurRadius: 28,
                offset: const Offset(0, 16),
              ),
              BoxShadow(
                color: tokens.detailBackdrop.withValues(alpha: 0.28),
                blurRadius: 44,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: DemoImage(
            silhouette: silhouette,
            imageAsset: imageAsset,
            width: cardW,
            height: cardH,
            radius: AppSpacing.radiusLg,
            backgroundColor: tokens.bannerWarm,
          ),
        ),
      );
    }

    final collage = SizedBox(
      // Outer polaroid height + room for the fanned side cards' offset.
      height: cardH + 36,
      width: collageW,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Left + right cards fan out from behind.
          Positioned(
            left: 0,
            top: 18,
            child: _maybeAnimate(
              polaroid(
                silhouette: GarmentSilhouette.tee,
                imageAsset: EditorialAssets.sweater,
                angle: -0.16,
              ),
              (child) => child
                  .animate()
                  .fadeIn(duration: const Duration(milliseconds: 550))
                  .slideX(
                    begin: -0.45,
                    end: 0,
                    duration: const Duration(milliseconds: 750),
                    curve: Curves.easeOutBack,
                  )
                  .rotate(
                    begin: -0.12,
                    end: 0,
                    duration: const Duration(milliseconds: 750),
                  ),
            ),
          ),
          Positioned(
            right: 0,
            top: 18,
            child: _maybeAnimate(
              polaroid(
                silhouette: GarmentSilhouette.hoodie,
                imageAsset: EditorialAssets.hoodie,
                angle: 0.16,
              ),
              (child) => child
                  .animate(delay: const Duration(milliseconds: 160))
                  .fadeIn(duration: const Duration(milliseconds: 550))
                  .slideX(
                    begin: 0.45,
                    end: 0,
                    duration: const Duration(milliseconds: 750),
                    curve: Curves.easeOutBack,
                  )
                  .rotate(
                    begin: 0.12,
                    end: 0,
                    duration: const Duration(milliseconds: 750),
                  ),
            ),
          ),
          // Hero card springs in last, front and centre.
          _maybeAnimate(
            polaroid(
              silhouette: GarmentSilhouette.jacket,
              imageAsset: EditorialAssets.blazer,
              angle: -0.02,
            ),
            (child) => child
                .animate(delay: const Duration(milliseconds: 90))
                .fadeIn(duration: const Duration(milliseconds: 500))
                .scale(
                  begin: const Offset(0.82, 0.82),
                  end: const Offset(1, 1),
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeOutBack,
                )
                .slideY(
                  begin: 0.18,
                  end: 0,
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeOutBack,
                ),
          ),
        ],
      ),
    );

    return collage;
  }

  Widget _buildWordmark(AppTokens tokens, double fontSize) {
    final dotSize = (fontSize * 0.24).clamp(8.0, 11.0).toDouble();
    final wordmark = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // NOTE: kept as a single Text('vastra') for widget tests / semantics.
        Text(
          AppConfig.appName,
          style: context.textTheme.displayLarge?.copyWith(
            fontSize: fontSize,
            letterSpacing: -1.6,
            height: 1,
          ),
        ),
        SizedBox(width: fontSize * 0.15),
        Padding(
          padding: EdgeInsets.only(bottom: fontSize * 0.15),
          child: _maybeAnimate(
            Container(
              width: dotSize,
              height: dotSize,
              decoration: BoxDecoration(
                color: tokens.ratingStar,
                shape: BoxShape.circle,
              ),
            ),
            (child) => child
                .animate(delay: const Duration(milliseconds: 720))
                .scale(
                  begin: const Offset(0, 0),
                  end: const Offset(1, 1),
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutBack,
                )
                .moveY(
                  begin: 0,
                  end: -5,
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutBack,
                ),
          ),
        ),
      ],
    );

    return _maybeAnimate(
      wordmark,
      (child) => child
          .animate(delay: const Duration(milliseconds: 380))
          .fadeIn(duration: const Duration(milliseconds: 500))
          .slideY(
            begin: 0.35,
            end: 0,
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutBack,
          )
          .scale(
            begin: const Offset(0.94, 0.94),
            end: const Offset(1, 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutBack,
          ),
    );
  }

  Widget _buildTagline(AppTokens tokens, double usableW) {
    // Tighten tracking on narrow screens so the studio line never wraps.
    final tracking = usableW < 300 ? 1.3 : 2.2;
    final tagline = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          AppConfig.appTagline,
          style: context.textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xxs + 2),
        Text(
          AppConfig.studioTitle.toUpperCase(),
          style: context.textTheme.labelMedium?.copyWith(
            color: tokens.inkSubtle,
            fontWeight: FontWeight.w700,
            letterSpacing: tracking,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );

    return _maybeAnimate(
      tagline,
      (child) => child
          .animate(delay: const Duration(milliseconds: 620))
          .fadeIn(duration: const Duration(milliseconds: 550))
          .slideY(
            begin: 0.3,
            end: 0,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutBack,
          ),
    );
  }

  /// A row of "stitches" that fill one by one — a tailor's progress bar.
  /// Segment widths are budgeted from [maxWidth] so the bar (even fully
  /// filled) always fits the available width.
  Widget _buildStitchBar(AppTokens tokens, double maxWidth) {
    const stitchCount = 14;
    const marginTotal = stitchCount * 5.0; // 2.5px each side of every stitch
    final filledW = ((maxWidth - marginTotal) / stitchCount)
        .clamp(4.0, 16.0)
        .toDouble();
    final unfilledW = filledW * 0.62;

    final bar = TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: _animationsEnabled
          ? const Duration(milliseconds: 1350)
          : Duration.zero,
      curve: Curves.easeInOut,
      builder: (context, progress, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(stitchCount, (index) {
            final filled = progress * stitchCount > index;
            return AnimatedContainer(
              duration: _animationsEnabled
                  ? const Duration(milliseconds: 220)
                  : Duration.zero,
              curve: Curves.easeOutBack,
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              width: filled ? filledW : unfilledW,
              height: 6,
              decoration: BoxDecoration(
                color: filled ? tokens.ink : tokens.border,
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              ),
            );
          }),
        );
      },
    );

    return _maybeAnimate(
      bar,
      (child) => child
          .animate(delay: const Duration(milliseconds: 300))
          .fadeIn(duration: const Duration(milliseconds: 400)),
    );
  }
}
