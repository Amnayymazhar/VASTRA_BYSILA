import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vastra_bysila/core/theme/app_colors.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';

/// Theme colors exposed to widgets that need the Vastra-specific palette.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.bannerWarm,
    required this.detailBackdrop,
    required this.ink,
    required this.inkMuted,
    required this.inkSubtle,
    required this.border,
    required this.accent,
    required this.onAccent,
    required this.badgeAlert,
    required this.ratingStar,
    required this.statusPendingFg,
    required this.statusPendingBg,
    required this.statusProgressFg,
    required this.statusProgressBg,
    required this.statusReadyFg,
    required this.statusReadyBg,
    required this.statusDeliveredFg,
    required this.statusDeliveredBg,
    required this.statusAlertFg,
    required this.statusAlertBg,
  });

  final Color background;
  final Color surface;
  final Color surfaceSubtle;
  final Color bannerWarm;
  final Color detailBackdrop;
  final Color ink;
  final Color inkMuted;
  final Color inkSubtle;
  final Color border;
  final Color accent;
  final Color onAccent;
  final Color badgeAlert;
  final Color ratingStar;
  final Color statusPendingFg;
  final Color statusPendingBg;
  final Color statusProgressFg;
  final Color statusProgressBg;
  final Color statusReadyFg;
  final Color statusReadyBg;
  final Color statusDeliveredFg;
  final Color statusDeliveredBg;
  final Color statusAlertFg;
  final Color statusAlertBg;

  static const AppTokens light = AppTokens(
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceSubtle: AppColors.surfaceSubtle,
    bannerWarm: AppColors.bannerWarm,
    detailBackdrop: AppColors.detailBackdrop,
    ink: AppColors.ink,
    inkMuted: AppColors.inkMuted,
    inkSubtle: AppColors.inkSubtle,
    border: AppColors.border,
    accent: AppColors.accent,
    onAccent: AppColors.onAccent,
    badgeAlert: AppColors.badgeAlert,
    ratingStar: AppColors.ratingStar,
    statusPendingFg: AppColors.statusPendingFg,
    statusPendingBg: AppColors.statusPendingBg,
    statusProgressFg: AppColors.statusProgressFg,
    statusProgressBg: AppColors.statusProgressBg,
    statusReadyFg: AppColors.statusReadyFg,
    statusReadyBg: AppColors.statusReadyBg,
    statusDeliveredFg: AppColors.statusDeliveredFg,
    statusDeliveredBg: AppColors.statusDeliveredBg,
    statusAlertFg: AppColors.statusAlertFg,
    statusAlertBg: AppColors.statusAlertBg,
  );

  @override
  AppTokens copyWith({
    Color? background,
    Color? surface,
    Color? surfaceSubtle,
    Color? bannerWarm,
    Color? detailBackdrop,
    Color? ink,
    Color? inkMuted,
    Color? inkSubtle,
    Color? border,
    Color? accent,
    Color? onAccent,
  }) {
    return AppTokens(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      bannerWarm: bannerWarm ?? this.bannerWarm,
      detailBackdrop: detailBackdrop ?? this.detailBackdrop,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      inkSubtle: inkSubtle ?? this.inkSubtle,
      border: border ?? this.border,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      badgeAlert: badgeAlert,
      ratingStar: ratingStar,
      statusPendingFg: statusPendingFg,
      statusPendingBg: statusPendingBg,
      statusProgressFg: statusProgressFg,
      statusProgressBg: statusProgressBg,
      statusReadyFg: statusReadyFg,
      statusReadyBg: statusReadyBg,
      statusDeliveredFg: statusDeliveredFg,
      statusDeliveredBg: statusDeliveredBg,
      statusAlertFg: statusAlertFg,
      statusAlertBg: statusAlertBg,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    // Flutter calls this while animating between themes.
    if (other is! AppTokens) return this;
    return AppTokens(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      bannerWarm: Color.lerp(bannerWarm, other.bannerWarm, t)!,
      detailBackdrop: Color.lerp(detailBackdrop, other.detailBackdrop, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      inkSubtle: Color.lerp(inkSubtle, other.inkSubtle, t)!,
      border: Color.lerp(border, other.border, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      badgeAlert: Color.lerp(badgeAlert, other.badgeAlert, t)!,
      ratingStar: Color.lerp(ratingStar, other.ratingStar, t)!,
      statusPendingFg: Color.lerp(statusPendingFg, other.statusPendingFg, t)!,
      statusPendingBg: Color.lerp(statusPendingBg, other.statusPendingBg, t)!,
      statusProgressFg: Color.lerp(statusProgressFg, other.statusProgressFg, t)!,
      statusProgressBg: Color.lerp(statusProgressBg, other.statusProgressBg, t)!,
      statusReadyFg: Color.lerp(statusReadyFg, other.statusReadyFg, t)!,
      statusReadyBg: Color.lerp(statusReadyBg, other.statusReadyBg, t)!,
      statusDeliveredFg:
          Color.lerp(statusDeliveredFg, other.statusDeliveredFg, t)!,
      statusDeliveredBg:
          Color.lerp(statusDeliveredBg, other.statusDeliveredBg, t)!,
      statusAlertFg: Color.lerp(statusAlertFg, other.statusAlertFg, t)!,
      statusAlertBg: Color.lerp(statusAlertBg, other.statusAlertBg, t)!,
    );
  }
}

extension AppThemeX on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>() ?? AppTokens.light;
  TextTheme get textTheme => Theme.of(this).textTheme;
}

class AppTheme {
  const AppTheme._();

  /// Builds the shared light theme, including typography and component styles.
  static ThemeData light() {
    final baseBody = GoogleFonts.dmSansTextTheme();
    final textTheme = baseBody.copyWith(
      displayLarge: GoogleFonts.bricolageGrotesque(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.9,
        height: 1.1,
        color: AppColors.ink,
      ),
      headlineMedium: GoogleFonts.bricolageGrotesque(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        height: 1.16,
        color: AppColors.ink,
      ),
      titleLarge: GoogleFonts.bricolageGrotesque(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.35,
        height: 1.24,
        color: AppColors.ink,
      ),
      titleMedium: GoogleFonts.dmSans(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: AppColors.ink,
      ),
      bodyLarge: GoogleFonts.dmSans(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: AppColors.ink,
      ),
      bodyMedium: GoogleFonts.dmSans(
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: AppColors.inkMuted,
      ),
      labelLarge: GoogleFonts.dmSans(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.05,
        color: AppColors.ink,
      ),
      labelMedium: GoogleFonts.dmSans(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.15,
        color: AppColors.inkMuted,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.accent,
        onPrimary: AppColors.onAccent,
        surface: AppColors.surface,
        onSurface: AppColors.ink,
        outline: AppColors.border,
        error: AppColors.statusAlertFg,
      ),
      textTheme: textTheme,
      extensions: const [AppTokens.light],
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
