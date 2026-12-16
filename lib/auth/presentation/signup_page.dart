import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/auth/application/auth_controller.dart';
import 'package:vastra_bysila/auth/presentation/widgets/auth_scaffold.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/widgets/app_button.dart';
import 'package:vastra_bysila/core/widgets/app_text_field.dart';

/// Signup — sibling to Login, aligned to the same redesign:
/// shared [AuthScaffold] chassis, staggered field + CTA layout, and the
/// same divider-and-section pattern as Login.
/// Signup's own twist is the cool wash, animated stitch header,
/// back button, live password strength meter and a compact
/// "what you get" strip with honest product-flow details.
class SignupPage extends ConsumerStatefulWidget {
  const SignupPage({super.key});

  @override
  ConsumerState<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends ConsumerState<SignupPage>
    with SingleTickerProviderStateMixin {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _nameError;
  String? _emailError;
  String? _passwordError;
  late final AnimationController _shakeController;

  bool get _animationsEnabled =>
      !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  int _strengthScore(String password) {
    if (password.isEmpty) return 0;
    var score = 0;
    if (password.length >= 6) score++;
    if (password.length >= 10) score++;
    if (RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[a-z]').hasMatch(password)) {
      score++;
    }
    if (RegExp(r'\d').hasMatch(password) ||
        RegExp(r'[^A-Za-z0-9]').hasMatch(password)) {
      score++;
    }
    return score.clamp(0, 4);
  }

  bool _validate() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    String? nameErr;
    String? emailErr;
    String? passErr;

    if (name.length < 2) nameErr = 'Enter your full name.';
    if (email.isEmpty || !email.contains('@')) {
      emailErr = 'Enter a valid email address.';
    }
    if (password.length < 6) {
      passErr = 'Password must be at least 6 characters.';
    }

    setState(() {
      _nameError = nameErr;
      _emailError = emailErr;
      _passwordError = passErr;
    });
    if (nameErr != null || emailErr != null || passErr != null) {
      // Shake without remounting the form: only this controller runs,
      // the text fields rebuild in place to show the error text.
      if (_animationsEnabled) _shakeController.forward(from: 0);
      HapticFeedback.mediumImpact();
      return false;
    }
    return true;
  }

  Future<void> _submit() async {
    if (!_validate()) return;
    await ref
        .read(authControllerProvider.notifier)
        .signup(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
    if (mounted && ref.read(authControllerProvider).valueOrNull != null) {
      HapticFeedback.lightImpact();
    }
  }

  String _authRoute(String path) {
    final returnTo = GoRouterState.of(context).uri.queryParameters['returnTo'];
    return returnTo == null
        ? path
        : '$path?returnTo=${Uri.encodeComponent(returnTo)}';
  }

  /// Decaying sine offset driven by [_shakeController]. The child is
  /// never remounted or re-created — only its x offset animates — so
  /// text fields keep focus, cursor and typed content on error.
  Widget _applyShake(Widget child) {
    if (!_animationsEnabled) return child;
    return AnimatedBuilder(
      animation: _shakeController,
      child: child,
      builder: (context, animatedChild) {
        final t = _shakeController.value;
        final offset = t == 0 ? 0.0 : math.sin(t * math.pi * 5) * 10 * (1 - t);
        return Transform.translate(
          offset: Offset(offset, 0),
          child: animatedChild,
        );
      },
    );
  }

  Widget _staggered(Widget child, int index) {
    if (!_animationsEnabled) return child;
    return child
        .animate(delay: Duration(milliseconds: 260 + index * 110))
        .fadeIn(duration: const Duration(milliseconds: 420))
        .slideY(
          begin: 0.22,
          duration: const Duration(milliseconds: 520),
          curve: Curves.easeOutBack,
        );
  }

  Widget _strengthMeter(AppTokens tokens, int score, bool hasPassword) {
    const labels = ['Too weak', 'Fair', 'Good', 'Strong', 'Excellent'];
    final colors = <Color>[
      tokens.border,
      tokens.statusAlertFg,
      tokens.ratingStar,
      tokens.statusReadyFg,
      tokens.statusReadyFg,
    ];
    final activeColor = hasPassword ? colors[score] : tokens.border;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List.generate(4, (index) {
            final filled = hasPassword && index < score;
            return Expanded(
              child: AnimatedContainer(
                duration: _animationsEnabled
                    ? const Duration(milliseconds: 320)
                    : Duration.zero,
                curve: Curves.easeOutBack,
                height: 6,
                margin: EdgeInsets.only(
                  right: index == 3 ? 0 : AppSpacing.xxs + 2,
                ),
                decoration: BoxDecoration(
                  color: filled ? activeColor : tokens.surfaceSubtle,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  border: filled ? null : Border.all(color: tokens.border),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: AppSpacing.xxs + 2),
        AnimatedSwitcher(
          duration: _animationsEnabled
              ? const Duration(milliseconds: 240)
              : Duration.zero,
          child: Text(
            hasPassword
                ? 'Password strength: ${labels[score]}'
                : 'Use 6+ characters — longer with numbers is stronger.',
            key: ValueKey(hasPassword ? 'strength-$score' : 'strength-empty'),
            style: context.textTheme.labelMedium?.copyWith(
              color: hasPassword ? activeColor : tokens.inkSubtle,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  /// Mirrors Login's `_divider` helper — hairline filling the space
  /// either side of a section label.
  Widget _divider(AppTokens tokens) {
    return Expanded(
      child: Divider(color: tokens.border, thickness: 1, height: 1),
    );
  }

  /// One compact perk cell for the three-up strip: small icon square
  /// over a single label. ~64dp tall, so the strip costs a third of
  /// the height of stacked rows and the page fits without scrolling.
  Widget _perk(AppTokens tokens, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xxs,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: tokens.surfaceSubtle,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(icon, size: 17, color: tokens.ink),
          ),
          const SizedBox(height: AppSpacing.xxs + 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: context.textTheme.labelMedium?.copyWith(
              color: tokens.ink,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authControllerProvider, (previous, next) {
      if (next.hasError && previous?.error != next.error) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(authErrorMessage(next.error!))));
      }
    });
    final isLoading = ref.watch(authControllerProvider).isLoading;
    final tokens = context.tokens;
    final password = _passwordController.text;
    final score = _strengthScore(password);

    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _staggered(
          AppTextField(
            label: 'Full name',
            controller: _nameController,
            hint: 'Aarav Mehta',
            prefixIcon: Icons.person_outline_rounded,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            errorText: _nameError,
            compact: true,
            onChanged: (_) {
              if (_nameError != null) setState(() => _nameError = null);
            },
          ),
          0,
        ),
        const SizedBox(height: AppSpacing.sm),
        _staggered(
          AppTextField(
            label: 'Email',
            controller: _emailController,
            hint: 'you@example.com',
            prefixIcon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            errorText: _emailError,
            compact: true,
            onChanged: (_) {
              if (_emailError != null) setState(() => _emailError = null);
            },
          ),
          1,
        ),
        const SizedBox(height: AppSpacing.sm),
        _staggered(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: 'Create password',
                controller: _passwordController,
                hint: 'Minimum 6 characters',
                prefixIcon: Icons.lock_outline_rounded,
                obscureText: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                errorText: _passwordError,
                compact: true,
                onChanged: (_) {
                  setState(() {
                    if (_passwordError != null) _passwordError = null;
                  });
                },
              ),
              const SizedBox(height: AppSpacing.xxs + 2),
              _strengthMeter(tokens, score, password.isNotEmpty),
            ],
          ),
          2,
        ),
        const SizedBox(height: AppSpacing.md),
        _staggered(
          AppButton(
            label: 'Create account',
            icon: Icons.person_add_alt_1_rounded,
            isLoading: isLoading,
            onPressed: _submit,
          ),
          3,
        ),
        const SizedBox(height: AppSpacing.md),
        _staggered(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _divider(tokens),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: Text(
                      'WHAT YOU GET',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.labelMedium?.copyWith(
                        color: tokens.inkSubtle,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  _divider(tokens),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _perk(
                      tokens,
                      Icons.straighten_rounded,
                      'Size options',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: _perk(tokens, Icons.image_outlined, 'Your artwork'),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: _perk(
                      tokens,
                      Icons.local_shipping_outlined,
                      'Request updates',
                    ),
                  ),
                ],
              ),
            ],
          ),
          4,
        ),
      ],
    );

    return AuthScaffold(
      title: 'Join the studio',
      subtitle: 'Create your maker account — save sizes, reference artwork and follow every order.',
      gradientTop: tokens.statusProgressBg,
      gradientBottom: tokens.statusReadyBg,
      pillIcon: Icons.person_add_alt_1_rounded,
      pillLabel: 'JOIN THE STUDIO',
      onBack: () => context.go(_authRoute(AppRoutes.login)),
      bottom: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              'Already have an account?',
              style: context.textTheme.bodyMedium,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: () => context.go(_authRoute(AppRoutes.login)),
            style: TextButton.styleFrom(
              minimumSize: const Size(
                AppSpacing.minTouchTarget,
                AppSpacing.minTouchTarget,
              ),
              foregroundColor: tokens.ink,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            ),
            child: const Text('Sign in'),
          ),
        ],
      ),
      children: [_applyShake(form)],
    );
  }
}
