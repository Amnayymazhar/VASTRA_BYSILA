import 'package:flutter/material.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';

/// A consistent square icon button with an optional count or alert badge.
class IconSquareButton extends StatelessWidget {
  const IconSquareButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.showBadge = false,
    this.badgeCount = 0,
    this.backgroundColor,
    this.foregroundColor,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool showBadge;
  final int badgeCount;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final bg = backgroundColor ?? tokens.surface;
    final fg = foregroundColor ?? tokens.ink;

    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            side: BorderSide(color: tokens.border),
          ),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            child: SizedBox(
              width: AppSpacing.minTouchTarget,
              height: AppSpacing.minTouchTarget,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(icon, size: 20, color: fg),
                  if (showBadge || badgeCount > 0)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        width: badgeCount > 0 ? 14 : 8,
                        height: badgeCount > 0 ? 14 : 8,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: tokens.badgeAlert,
                          shape: BoxShape.circle,
                        ),
                        child: badgeCount > 0
                            ? Text(
                                badgeCount > 9 ? '9+' : '$badgeCount',
                                style: context.textTheme.labelMedium?.copyWith(
                                  color: tokens.onAccent,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  height: 1,
                                ),
                              )
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
