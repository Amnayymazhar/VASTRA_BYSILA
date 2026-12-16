import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vastra_bysila/admin/dashboard/application/admin_dashboard_controller.dart';
import 'package:vastra_bysila/admin/products/presentation/admin_products_page.dart';
import 'package:vastra_bysila/auth/application/auth_controller.dart';
import 'package:vastra_bysila/core/config/app_config.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/theme/app_responsive.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/widgets/app_button.dart';
import 'package:vastra_bysila/shared/models/user.dart';

class AdminSettingsPage extends ConsumerStatefulWidget {
  const AdminSettingsPage({super.key});

  @override
  ConsumerState<AdminSettingsPage> createState() => _AdminSettingsPageState();
}

class _AdminSettingsPageState extends ConsumerState<AdminSettingsPage> {
  bool _savingStorageProvider = false;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'VS';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> _selectStorageProvider(StorageProvider provider) async {
    setState(() => _savingStorageProvider = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .updateStorageProvider(provider);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _savingStorageProvider = false);
    }
  }

  Future<void> _signOut() async {
    try {
      await ref.read(authControllerProvider.notifier).logout();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(authErrorMessage(error))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final ordersCount =
        ref.watch(adminAllOrdersProvider).valueOrNull?.length ?? 0;
    final productsCount =
        ref.watch(adminProductsProvider).valueOrNull?.length ?? 0;
    final tokens = context.tokens;
    final responsive = AppResponsive.of(context);
    final animationsEnabled =
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    final bottomPad = responsive.isTablet
        ? AppSpacing.xl
        : AppSpacing.floatingNavClearance;

    Widget animateSection(Widget child, int delayMs) {
      if (!animationsEnabled) return child;
      return child
          .animate(delay: Duration(milliseconds: delayMs))
          .fadeIn(duration: AppMotion.medium, curve: AppMotion.easeOut)
          .slideY(
            begin: 0.05,
            duration: AppMotion.medium,
            curve: AppMotion.easeOutQuart,
          );
    }

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        bottom: false,
        child: ResponsiveCenter(
          maxWidth: 760,
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(adminAllOrdersProvider);
              ref.invalidate(adminProductsProvider);
              await Future.wait([
                ref.read(adminAllOrdersProvider.future),
                ref.read(adminProductsProvider.future),
              ]);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                responsive.horizontalPadding,
                AppSpacing.sm,
                responsive.horizontalPadding,
                bottomPad,
              ),
              children: [
                // Studio Profile Hero
                animateSection(
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          tokens.bannerWarm,
                          tokens.bannerWarm.withValues(alpha: 0.45),
                          tokens.surfaceSubtle,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: tokens.accent,
                            boxShadow: [
                              BoxShadow(
                                color: tokens.ink.withValues(alpha: 0.14),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _initials(user?.name ?? ''),
                            style: context.textTheme.headlineMedium?.copyWith(
                              color: tokens.onAccent,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          user?.name ?? 'Admin account',
                          style: context.textTheme.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? 'Account details unavailable',
                          style: context.textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          alignment: WrapAlignment.center,
                          children: [
                            _BadgePill(
                              icon: Icons.auto_awesome_rounded,
                              label: AppConfig.studioTitle,
                            ),
                            _BadgePill(
                              icon: Icons.receipt_long_rounded,
                              label: '$ordersCount Orders',
                            ),
                            _BadgePill(
                              icon: Icons.checkroom_rounded,
                              label: '$productsCount Pieces',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  80,
                ),
                const SizedBox(height: AppSpacing.lg),
                // Admin access is provisioned out-of-band by a trusted owner.
                animateSection(
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.admin_panel_settings_outlined,
                            color: tokens.inkMuted),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Admin access is assigned by a trusted project owner in Firebase. '
                            'The app does not let users grant themselves admin access.',
                            style: context.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                  160,
                ),
                const SizedBox(height: AppSpacing.md),
                animateSection(
                  Material(
                    color: tokens.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      side: BorderSide(color: tokens.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.md,
                            AppSpacing.md,
                            AppSpacing.xs,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Image storage',
                                style: context.textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                'Choose where this account uploads product and order images. '
                                'The choice is saved in your account preferences.',
                                style: context.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        RadioListTile<StorageProvider>(
                          value: StorageProvider.firebase,
                          groupValue:
                              user?.storageProvider ??
                              StorageProvider.firebase,
                          onChanged: _savingStorageProvider
                              ? null
                              : (value) {
                                  if (value != null) {
                                    _selectStorageProvider(value);
                                  }
                                },
                          title: const Text('Firebase Storage'),
                          subtitle: const Text('Use the configured Firebase bucket'),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                          ),
                        ),
                        RadioListTile<StorageProvider>(
                          value: StorageProvider.supabase,
                          groupValue:
                              user?.storageProvider ??
                              StorageProvider.firebase,
                          onChanged:
                              _savingStorageProvider ||
                                  !AppConfig.hasSupabaseConfig
                              ? null
                              : (value) {
                                  if (value != null) {
                                    _selectStorageProvider(value);
                                  }
                                },
                          title: const Text('Supabase Storage'),
                          subtitle: Text(
                            AppConfig.hasSupabaseConfig
                                ? 'Use the configured Supabase buckets'
                                : 'Set SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY to enable',
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                          ),
                        ),
                      ],
                    ),
                  ),
                  180,
                ),
                const SizedBox(height: AppSpacing.md),
                animateSection(
                  Material(
                    color: tokens.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      side: BorderSide(color: tokens.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.md,
                            AppSpacing.md,
                            AppSpacing.xs,
                          ),
                          child: Text(
                            'This app accepts order requests; it does not collect payment.',
                            style: context.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                  200,
                ),
                const SizedBox(height: AppSpacing.md),
                animateSection(
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: tokens.surfaceSubtle,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.payments_outlined,
                          size: 20,
                          color: tokens.inkMuted,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Studio Currency: ${AppConfig.currencySymbol} (USD)',
                            style: context.textTheme.bodyMedium?.copyWith(
                              color: tokens.ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  220,
                ),
                const SizedBox(height: AppSpacing.xl),
                animateSection(
                  AppButton(
                    label: 'Sign out',
                    variant: AppButtonVariant.secondary,
                    icon: Icons.logout_rounded,
                    onPressed: _signOut,
                  ),
                  280,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BadgePill extends StatelessWidget {
  const _BadgePill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs + 2,
      ),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: tokens.ink),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.labelMedium?.copyWith(
                color: tokens.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
