import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';

/// Premium shell shared by Login / Signup.
///
/// The *chassis* (animated gradient wash, drifting blobs, animated
/// stitch-and-needle header, raised form card) is shared, but every
/// visual choice is passed in — gradient colours and pill — so Login
/// and Signup feel like siblings, not twins.
///
/// Decorative motion runs on tickers and freezes under reduced-motion.
class AuthScaffold extends StatefulWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    required this.gradientTop,
    required this.gradientBottom,
    required this.pillIcon,
    required this.pillLabel,
    this.bottom,
    this.onBack,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  final Color gradientTop;
  final Color gradientBottom;
  final IconData pillIcon;
  final String pillLabel;

  /// Rendered under the form card (e.g. the switch-account row).
  final Widget? bottom;

  /// When set, a circular back button appears top-left.
  final VoidCallback? onBack;

  @override
  State<AuthScaffold> createState() => _AuthScaffoldState();
}

class _AuthScaffoldState extends State<AuthScaffold>
    with TickerProviderStateMixin {
  late final AnimationController _floatController;
  late final AnimationController _needleController;

  bool get _animationsEnabled =>
      !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);
    _needleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatController.dispose();
    _needleController.dispose();
    super.dispose();
  }

  Widget _maybeAnimate(Widget child, Widget Function(Widget) animation) {
    return _animationsEnabled ? animation(child) : child;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.background,
      body: Stack(
        children: [
          // Animated gradient wash — colours differ per screen.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    widget.gradientTop,
                    tokens.background,
                    widget.gradientBottom.withValues(alpha: 0.6),
                  ],
                  stops: const [0, 0.55, 1],
                ),
              ),
            ),
          ),
          // Drifting blobs for depth — they float on the same ticker.
          AnimatedBuilder(
            animation: _floatController,
            builder: (context, _) {
              final t = _animationsEnabled ? _floatController.value : 0.0;
              final drift = math.sin(t * math.pi) * 10;
              return Stack(
                children: [
                  Positioned(
                    top: -90 + drift,
                    right: -70 - drift * 0.5,
                    child: _blob(
                      220,
                      tokens.detailBackdrop.withValues(alpha: 0.32),
                    ),
                  ),
                  Positioned(
                    top: 180 - drift * 0.7,
                    left: -80 + drift * 0.4,
                    child: _blob(150, tokens.surface.withValues(alpha: 0.8)),
                  ),
                  Positioned(
                    bottom: -70 + drift * 0.6,
                    right: -40 - drift * 0.3,
                    child: _blob(170, tokens.bannerWarm.withValues(alpha: 0.9)),
                  ),
                ],
              );
            },
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Height-aware: on short screens (or with the keyboard
                // up) the hero shrinks and padding tightens so the form
                // fits without scrolling. The scroll view remains only
                // as a fallback for very small heights.
                final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
                final compact =
                    constraints.maxHeight < 700 || keyboardInset > 0;
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    compact ? AppSpacing.md : AppSpacing.xl,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildTopRow(tokens),
                          SizedBox(
                            height: compact ? AppSpacing.xxs : AppSpacing.sm,
                          ),
                          _buildStitchHeader(tokens),
                          SizedBox(
                            height: compact ? AppSpacing.xs : AppSpacing.md,
                          ),
                          _buildFormCard(tokens, compact: compact),
                          if (widget.bottom != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            widget.bottom!,
                          ],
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
    );
  }

  Widget _blob(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _buildTopRow(AppTokens tokens) {
    final row = Row(
      children: [
        if (widget.onBack != null) ...[
          Material(
            color: tokens.surface.withValues(alpha: 0.92),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              side: BorderSide(color: tokens.border),
            ),
            child: InkWell(
              onTap: widget.onBack,
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              child: const SizedBox(
                width: AppSpacing.minTouchTarget,
                height: AppSpacing.minTouchTarget,
                child: Icon(Icons.arrow_back_rounded, size: 20),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        Text(
          'vastra',
          style: context.textTheme.titleLarge?.copyWith(letterSpacing: -0.8),
        ),
        const SizedBox(width: 6),
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: tokens.ratingStar,
            shape: BoxShape.circle,
          ),
        ),
        const Spacer(),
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
              Icon(widget.pillIcon, size: 13, color: tokens.onAccent),
              const SizedBox(width: AppSpacing.xxs + 2),
              Text(
                widget.pillLabel,
                style: context.textTheme.labelMedium?.copyWith(
                  color: tokens.onAccent,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return _maybeAnimate(
      row,
      (child) => child
          .animate()
          .fadeIn(duration: AppMotion.medium, curve: AppMotion.easeOut)
          .slideY(begin: -0.35, duration: AppMotion.medium),
    );
  }

  /// Animated stitch header replacing the old garment-card collage:
  /// a dashed thread draws itself across the header while a needle
  /// rides along it, driven by [_needleController]. Slim (~52dp) so
  /// the form fits on screen without scrolling, and frozen under
  /// reduced-motion (thread fully drawn, needle parked at the end).
  Widget _buildStitchHeader(AppTokens tokens) {
    final header = SizedBox(
      height: 52,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return AnimatedBuilder(
            animation: _needleController,
            builder: (context, _) {
              final t = _animationsEnabled ? _needleController.value : 1.0;
              return CustomPaint(
                size: Size(constraints.maxWidth, 52),
                painter: _StitchPainter(
                  color: tokens.detailBackdrop,
                  ink: tokens.inkMuted,
                  progress: t,
                ),
              );
            },
          );
        },
      ),
    );

    return _maybeAnimate(
      header,
      (child) => child
          .animate()
          .fadeIn(duration: AppMotion.slow, curve: AppMotion.easeOut)
          .slideY(begin: 0.12, duration: AppMotion.slow),
    );
  }

  Widget _buildFormCard(AppTokens tokens, {bool compact = false}) {
    final card = Container(
      padding: EdgeInsets.all(compact ? AppSpacing.md : AppSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSheet),
        border: Border.all(color: tokens.border),
        boxShadow: [
          BoxShadow(
            color: tokens.ink.withValues(alpha: 0.10),
            blurRadius: 36,
            offset: const Offset(0, 18),
          ),
          BoxShadow(
            color: tokens.detailBackdrop.withValues(alpha: 0.22),
            blurRadius: 56,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title, style: context.textTheme.displayLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            widget.subtitle,
            maxLines: compact ? 1 : null,
            overflow: compact ? TextOverflow.ellipsis : null,
            style: context.textTheme.bodyMedium,
          ),
          SizedBox(height: compact ? AppSpacing.sm : AppSpacing.lg),
          ...widget.children,
        ],
      ),
    );

    return _maybeAnimate(
      card,
      (child) => child
          .animate()
          .fadeIn(
            delay: const Duration(milliseconds: 140),
            duration: AppMotion.slow,
            curve: AppMotion.easeOut,
          )
          .slideY(
            begin: 0.22,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutBack,
          )
          .scale(
            begin: const Offset(0.97, 0.97),
            end: const Offset(1, 1),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutBack,
          ),
    );
  }
}

/// Paints the stitch header: a wavy dashed thread revealed up to
/// [progress] across the width, faint guide thread ahead of the
/// needle, spool dots at both ends, and the needle itself.
class _StitchPainter extends CustomPainter {
  const _StitchPainter({
    required this.color,
    required this.ink,
    required this.progress,
  });

  final Color color;
  final Color ink;
  final double progress;

  double _yAt(double x, double width, double midY) {
    final phase = (x / width) * math.pi * 4;
    return midY + math.sin(phase) * 9;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final midY = size.height / 2;
    final limit = progress * width;

    // Faint guide thread across the full width.
    final guidePath = Path();
    for (var x = 0.0; x <= width; x += 8) {
      final y = _yAt(x, width, midY);
      if (x == 0) {
        guidePath.moveTo(x, y);
      } else {
        guidePath.lineTo(x, y);
      }
    }
    canvas.drawPath(
      guidePath,
      Paint()
        ..color = color.withValues(alpha: 0.18)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke,
    );

    // Stitched dashes revealed up to the needle.
    final threadPaint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    var x = 0.0;
    while (x < limit) {
      final end = math.min(x + 11, limit);
      canvas.drawLine(
        Offset(x, _yAt(x, width, midY)),
        Offset(end, _yAt(end, width, midY)),
        threadPaint,
      );
      x += 18;
    }

    // Spool dots at both ends.
    final dotPaint = Paint()..color = ink;
    canvas.drawCircle(Offset(2, _yAt(2, width, midY)), 3.5, dotPaint);
    canvas.drawCircle(
      Offset(width - 2, _yAt(width - 2, width, midY)),
      3.5,
      dotPaint,
    );

    // Needle riding the thread end, angled along the curve.
    final nx = limit.clamp(6.0, width - 6);
    final ny = _yAt(nx, width, midY);
    final slope = _yAt(nx + 1, width, midY) - _yAt(nx - 1, width, midY);
    canvas.save();
    canvas.translate(nx, ny);
    canvas.rotate(math.atan2(slope, 2));
    canvas.drawLine(
      const Offset(-14, 0),
      const Offset(14, 0),
      Paint()
        ..color = ink
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(const Offset(9, 0), 2.2, dotPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StitchPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.ink != ink;
}
