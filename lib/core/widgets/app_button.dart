import 'package:flutter/material.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';

enum AppButtonVariant { primary, secondary, ghost }

/// A shared button with consistent loading, disabled, and pressed states.
class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final IconData? icon;
  final bool expand;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    // A missing callback or active loading state both make the button inert.
    final enabled = widget.onPressed != null && !widget.isLoading;

    final Color bgColor;
    final Color fgColor;
    final BorderSide side;

    switch (widget.variant) {
      case AppButtonVariant.primary:
        bgColor = enabled ? tokens.accent : tokens.surfaceSubtle;
        fgColor = enabled ? tokens.onAccent : tokens.inkSubtle;
        side = BorderSide.none;
      case AppButtonVariant.secondary:
        bgColor = tokens.surface;
        fgColor = enabled ? tokens.ink : tokens.inkSubtle;
        side = BorderSide(color: tokens.border);
      case AppButtonVariant.ghost:
        bgColor = Colors.transparent;
        fgColor = enabled ? tokens.ink : tokens.inkSubtle;
        side = BorderSide.none;
    }

    final child = AnimatedSwitcher(
      duration: AppMotion.resolve(context, AppMotion.fast),
      child: widget.isLoading
          ? SizedBox(
              key: const ValueKey('loading'),
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: fgColor),
            )
          : Row(
              key: const ValueKey('label'),
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: 18, color: fgColor),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.labelLarge?.copyWith(
                      color: fgColor,
                    ),
                  ),
                ),
              ],
            ),
    );

    final button = AnimatedScale(
      scale: _pressed && enabled ? 0.97 : 1.0,
      duration: AppMotion.resolve(context, AppMotion.fast),
      curve: AppMotion.easeOut,
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          side: side,
        ),
        child: InkWell(
          onTap: enabled ? widget.onPressed : null,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
              minWidth: AppSpacing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );

    return widget.expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
