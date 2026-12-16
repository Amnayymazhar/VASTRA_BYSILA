import 'package:flutter/material.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';

/// A themed text field with optional password visibility and inline errors.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.errorText,
    this.obscureText = false,
    this.keyboardType,
    this.maxLines = 1,
    this.prefixIcon,
    this.onChanged,
    this.textInputAction,
    this.autofillHints,
    this.compact = false,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? errorText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final int maxLines;
  final IconData? prefixIcon;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;
  final List<String>? autofillHints;

  /// Tighter label gap + field padding, for dense forms (auth pages)
  /// that must fit a phone screen without scrolling.
  final bool compact;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscured = widget.obscureText;
  final FocusNode _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocus);
  }

  void _handleFocus() {
    if (!mounted) return;
    setState(() => _focused = _focusNode.hasFocus);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_handleFocus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.label, style: context.textTheme.labelLarge),
        SizedBox(
          height: widget.compact ? AppSpacing.xxs + 2 : AppSpacing.xs,
        ),
        TextField(
          controller: widget.controller,
          focusNode: _focusNode,
          obscureText: _obscured,
          keyboardType: widget.keyboardType,
          maxLines: widget.obscureText ? 1 : widget.maxLines,
          onChanged: widget.onChanged,
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          cursorColor: tokens.ink,
          style: context.textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: context.textTheme.bodyMedium?.copyWith(
              color: tokens.inkSubtle,
            ),
            filled: true,
            // Lifts to pure surface when focused so the field feels active.
            fillColor: _focused ? tokens.surface : tokens.surfaceSubtle,
            contentPadding: EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: widget.compact ? AppSpacing.xs : AppSpacing.sm + 2,
            ),
            prefixIcon: widget.prefixIcon != null
                ? Icon(
                    widget.prefixIcon,
                    size: 20,
                    color: _focused ? tokens.ink : tokens.inkMuted,
                  )
                : null,
            suffixIcon: widget.obscureText
                ? IconButton(
                    tooltip: _obscured ? 'Show password' : 'Hide password',
                    onPressed: () => setState(() => _obscured = !_obscured),
                    icon: Icon(
                      _obscured
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                      color: tokens.inkMuted,
                    ),
                  )
                : null,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              borderSide: BorderSide(
                color: hasError
                    ? tokens.statusAlertFg
                    : (_focused ? tokens.ink : Colors.transparent),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              borderSide: BorderSide(
                color: hasError ? tokens.statusAlertFg : tokens.ink,
                width: 1.5,
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: AppMotion.resolve(context, AppMotion.fast),
          curve: AppMotion.easeOut,
          child: hasError
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xxs + 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 14,
                        color: tokens.statusAlertFg,
                      ),
                      const SizedBox(width: AppSpacing.xxs + 2),
                      Flexible(
                        child: Text(
                          widget.errorText!,
                          style: context.textTheme.labelMedium?.copyWith(
                            color: tokens.statusAlertFg,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}
