import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/auth/application/auth_controller.dart';
import 'package:vastra_bysila/auth/presentation/widgets/auth_scaffold.dart';
import 'package:vastra_bysila/core/config/app_config.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/widgets/app_button.dart';
import 'package:vastra_bysila/core/widgets/app_text_field.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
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
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _validate() {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    String? emailErr;
    String? passErr;

    if (email.isEmpty || !email.contains('@')) {
      emailErr = 'Enter a valid email address.';
    }
    if (password.length < 6) {
      passErr = 'Password must be at least 6 characters.';
    }

    setState(() {
      _emailError = emailErr;
      _passwordError = passErr;
    });
    if (emailErr != null || passErr != null) {
      // Shake without remounting the form: only this controller runs,
      // the text fields rebuild in place to show the error text.
      if (_animationsEnabled) _shakeController.forward(from: 0);
      HapticFeedback.mediumImpact();
      return false;
    }
    return true;
  }

  Future<void> _submitWith(String email, String password) async {
    _emailController.text = email;
    _passwordController.text = password;
    setState(() {
      _emailError = null;
      _passwordError = null;
    });
    await ref
        .read(authControllerProvider.notifier)
        .login(email: email, password: password);
    if (mounted && ref.read(authControllerProvider).valueOrNull != null) {
      HapticFeedback.lightImpact();
    }
  }

  Future<void> _submit() async {
    if (!_validate()) return;
    await _submitWith(_emailController.text.trim(), _passwordController.text);
  }

  String _authRoute(String path) {
    final returnTo = GoRouterState.of(context).uri.queryParameters['returnTo'];
    return returnTo == null
        ? path
        : '$path?returnTo=${Uri.encodeComponent(returnTo)}';
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _emailError = 'Enter your email address first.');
      return;
    }

    try {
      await ref.read(authControllerProvider.notifier).resetPassword(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('If the account exists, a reset email was sent.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(authErrorMessage(error))),
        );
      }
    }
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
        final offset =
            t == 0 ? 0.0 : math.sin(t * math.pi * 5) * 10 * (1 - t);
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

  @override
  Widget build(BuildContext context) {
    ref.listen(authControllerProvider, (previous, next) {
      if (next.hasError && previous?.error != next.error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(authErrorMessage(next.error!))),
        );
      }
    });
    final isLoading = ref.watch(authControllerProvider).isLoading;
    final tokens = context.tokens;

    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
            onChanged: (_) {
              if (_emailError != null) setState(() => _emailError = null);
            },
          ),
          0,
        ),
        const SizedBox(height: AppSpacing.md),
        _staggered(
          AppTextField(
            label: 'Password',
            controller: _passwordController,
            hint: 'Minimum 6 characters',
            prefixIcon: Icons.lock_outline_rounded,
            obscureText: true,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            errorText: _passwordError,
            onChanged: (_) {
              if (_passwordError != null) {
                setState(() => _passwordError = null);
              }
            },
          ),
          1,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: isLoading ? null : _resetPassword,
            child: const Text('Forgot password?'),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _staggered(
          AppButton(
            label: 'Sign in',
            icon: Icons.arrow_forward_rounded,
            isLoading: isLoading,
            onPressed: _submit,
          ),
          3,
        ),
      ],
    );

    return AuthScaffold(
      title: 'Welcome back',
      subtitle:
          'Your saved pieces, custom orders and studio updates are waiting.',
      gradientTop: tokens.bannerWarm,
      gradientBottom: tokens.statusProgressBg,
      pillIcon: Icons.favorite_rounded,
      pillLabel: 'WELCOME BACK',
      bottom: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              'New to ${AppConfig.studioTitle}?',
              style: context.textTheme.bodyMedium,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: () => context.go(_authRoute(AppRoutes.signup)),
            style: TextButton.styleFrom(
              minimumSize: const Size(
                AppSpacing.minTouchTarget,
                AppSpacing.minTouchTarget,
              ),
              foregroundColor: tokens.ink,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            ),
            child: const Text('Create account'),
          ),
        ],
      ),
      children: [_applyShake(form)],
    );
  }
}
