import 'package:flutter/material.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';

/// Shared responsive layout metrics and breakpoints across buyer & admin views.
class AppResponsive {
  const AppResponsive({
    required this.size,
    required this.textScale,
  });

  final Size size;
  final double textScale;

  factory AppResponsive.of(BuildContext context) {
    return AppResponsive(
      size: MediaQuery.sizeOf(context),
      textScale: MediaQuery.textScalerOf(context).scale(16) / 16,
    );
  }

  double get width => size.width;
  double get height => size.height;

  bool get isExtraNarrow => width < 320;
  bool get isCompact => width < 360;
  bool get isTablet => width >= 720;
  bool get isDesktop => width >= 1080;
  bool get isShortHeight => height < 500;
  bool get isLargeText => textScale >= 1.35;

  double get horizontalPadding {
    if (isExtraNarrow) return AppSpacing.sm;
    if (isDesktop) return AppSpacing.xl;
    if (isTablet) return AppSpacing.lg;
    return AppSpacing.md;
  }

  int gridColumns({
    int compact = 1,
    int regular = 2,
    int tablet = 3,
    int desktop = 4,
  }) {
    if (isDesktop) return desktop;
    if (isTablet) return tablet;
    if (isCompact || isLargeText) return compact;
    return regular;
  }
}

/// Constrains content width on wide screens while keeping mobile full-bleed.
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = 1120,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: padding != null
            ? Padding(padding: padding!, child: child)
            : child,
      ),
    );
  }
}
