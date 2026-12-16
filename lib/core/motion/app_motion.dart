import 'package:flutter/material.dart';

/// Shared animation timings, curves, and accessibility-aware duration handling.
class AppMotion {
  const AppMotion._();

  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 420);
  static const Duration pageTransition = Duration(milliseconds: 340);
  static const Duration staggerStep = Duration(milliseconds: 45);

  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve easeOutQuart = Curves.easeOutQuart;
  static const Curve easeInOut = Curves.easeInOutCubic;

  static Duration resolve(BuildContext context, Duration duration) {
    // Respect the device's reduced-motion preference across the app.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return Duration.zero;
    }
    return duration;
  }
}
