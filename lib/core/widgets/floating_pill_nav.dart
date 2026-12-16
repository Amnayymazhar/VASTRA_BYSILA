import 'package:flutter/material.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';

/// One destination shown inside the buyer's floating navigation bar.
class FloatingNavItem {
  const FloatingNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// Compact bottom navigation that stays usable on narrow screens.
class FloatingPillNav extends StatelessWidget {
  const FloatingPillNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<FloatingNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final duration = AppMotion.resolve(context, AppMotion.medium);
    final animationsEnabled = !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

    final screenWidth = MediaQuery.sizeOf(context).width;
    // Leave more room around the bar on phones that have enough width.
    final outerHorizontalPadding =
        screenWidth < 360 ? AppSpacing.sm : AppSpacing.lg;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          outerHorizontalPadding,
          0,
          outerHorizontalPadding,
          AppSpacing.md,
        ),
        child: Center(
          heightFactor: 1,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimatedContainer(
            duration: duration,
            curve: AppMotion.easeOut,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              border: Border.all(color: tokens.border),
              boxShadow: [
                BoxShadow(
                  color: tokens.ink.withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(items.length, (index) {
                final item = items[index];
                final active = index == currentIndex;
                return Semantics(
                  button: true,
                  selected: active,
                  label: item.label,
                  child: Tooltip(
                    message: item.label,
                    child: InkWell(
                      onTap: () => onTap(index),
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusPill),
                      child: AnimatedContainer(
                        duration: duration,
                        curve: AppMotion.easeOut,
                        width: AppSpacing.minTouchTarget,
                        height: AppSpacing.minTouchTarget,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: active ? tokens.accent : Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                        child: animationsEnabled
                            ? AnimatedSwitcher(
                                duration: duration,
                                transitionBuilder: (child, animation) {
                                  return RotationTransition(
                                    turns: Tween(begin: 0.15, end: 0.0).animate(animation),
                                    child: FadeTransition(
                                      opacity: animation,
                                      child: ScaleTransition(
                                        scale: Tween(begin: 0.7, end: 1.0).animate(
                                          CurvedAnimation(parent: animation, curve: AppMotion.easeOut),
                                        ),
                                        child: child,
                                      ),
                                    ),
                                  );
                                },
                                child: Icon(
                                  active ? item.activeIcon : item.icon,
                                  key: ValueKey(active ? 'active-$index' : 'inactive-$index'),
                                  size: 21,
                                  color: active ? tokens.onAccent : tokens.inkMuted,
                                ),
                              )
                            : Icon(
                                active ? item.activeIcon : item.icon,
                                size: 21,
                                color: active ? tokens.onAccent : tokens.inkMuted,
                              ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        ),
      ),
    );
  }
}
