import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/auth/application/auth_controller.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/widgets/app_button.dart';
import 'package:vastra_bysila/public/catalog/application/catalog_controller.dart';
import 'package:vastra_bysila/public/orders/application/buyer_orders_controller.dart';
import 'package:vastra_bysila/public/profile/presentation/profile_actions.dart';
import 'package:vastra_bysila/shared/models/user.dart';

class BuyerProfilePage extends ConsumerWidget {
  const BuyerProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).valueOrNull;
    final favCount = ref.watch(favoritesProvider).length;
    final ordersCount = ref.watch(buyerOrdersProvider).valueOrNull?.length ?? 0;
    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(buyerOrdersProvider);
            await ref.read(buyerOrdersProvider.future);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Profile header with avatar and stats
              SliverToBoxAdapter(
                child:
                    _ProfileHeader(
                          user: user,
                          favCount: favCount,
                          ordersCount: ordersCount,
                        )
                        .animate(delay: const Duration(milliseconds: 100))
                        .fadeIn(
                          duration: AppMotion.medium,
                          curve: AppMotion.easeOut,
                        )
                        .slideY(
                          begin: -0.2,
                          duration: AppMotion.medium,
                          curve: AppMotion.easeOut,
                        ),
              ),
              // Quick actions
              SliverToBoxAdapter(
                child:
                    _QuickActions(favCount: favCount, ordersCount: ordersCount)
                        .animate(delay: const Duration(milliseconds: 200))
                        .fadeIn(
                          duration: AppMotion.medium,
                          curve: AppMotion.easeOut,
                        )
                        .slideY(
                          begin: 0.15,
                          duration: AppMotion.medium,
                          curve: AppMotion.easeOut,
                        ),
              ),
              // Settings sections
              SliverToBoxAdapter(
                child: _SettingsSections(user: user)
                    .animate(delay: const Duration(milliseconds: 300))
                    .fadeIn(
                      duration: AppMotion.medium,
                      curve: AppMotion.easeOut,
                    )
                    .slideY(
                      begin: 0.15,
                      duration: AppMotion.medium,
                      curve: AppMotion.easeOut,
                    ),
              ),
              // Account action
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.floatingNavClearance,
                ),
                sliver: SliverToBoxAdapter(
                  child:
                      AppButton(
                            label: user == null
                                ? 'Sign in or create account'
                                : 'Sign out',
                            variant: AppButtonVariant.secondary,
                            icon: user == null
                                ? Icons.login_rounded
                                : Icons.logout_rounded,
                            onPressed: user == null
                                ? () => context.go(AppRoutes.login)
                                : () => ref
                                      .read(authControllerProvider.notifier)
                                      .logout(),
                          )
                          .animate(delay: const Duration(milliseconds: 400))
                          .fadeIn(
                            duration: AppMotion.medium,
                            curve: AppMotion.easeOut,
                          )
                          .slideY(
                            begin: 0.15,
                            duration: AppMotion.medium,
                            curve: AppMotion.easeOut,
                          ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends ConsumerWidget {
  const _ProfileHeader({
    required this.user,
    required this.favCount,
    required this.ordersCount,
  });

  final AppUser? user;
  final int favCount;
  final int ordersCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final currentUser = user;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tokens.bannerWarm.withValues(alpha: 0.15),
            tokens.bannerWarm.withValues(alpha: 0.05),
            Colors.transparent,
          ],
          stops: const [0.0, 0.6, 1.0],
        ),
      ),
      child: Column(
        children: [
          // Avatar with profile editor shortcut.
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      tokens.bannerWarm,
                      tokens.bannerWarm.withValues(alpha: 0.8),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: tokens.bannerWarm.withValues(alpha: 0.4),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: tokens.ink.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    _getInitials(user?.name ?? ''),
                    style: context.textTheme.displayLarge?.copyWith(
                      color: tokens.onAccent,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.5,
                    ),
                  ),
                ),
              ),
              Material(
                color: tokens.surface,
                shape: CircleBorder(side: BorderSide(color: tokens.border)),
                child: IconButton(
                  tooltip: 'Edit profile details',
                  onPressed: currentUser == null
                      ? null
                      : () => showProfileEditor(context, ref, currentUser),
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  constraints: const BoxConstraints.tightFor(
                    width: AppSpacing.minTouchTarget,
                    height: AppSpacing.minTouchTarget,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // Name
          Text(
            user?.name ?? 'Account',
            style: context.textTheme.displayMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: tokens.ink,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xxs),
          // Email
          if (user?.email != null)
            Text(
              user!.email,
              style: context.textTheme.bodyMedium?.copyWith(
                color: tokens.inkMuted,
              ),
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: AppSpacing.lg),
          // Stats row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: _ProfileStat(
                  label: 'Saved',
                  value: favCount.toString(),
                  icon: Icons.favorite_rounded,
                  color: tokens.badgeAlert,
                ),
              ),
              _ProfileStatDivider(),
              Expanded(
                child: _ProfileStat(
                  label: 'Orders',
                  value: ordersCount.toString(),
                  icon: Icons.shopping_bag_rounded,
                  color: tokens.statusProgressFg,
                ),
              ),
              _ProfileStatDivider(),
              Expanded(
                child: _ProfileStat(
                  label: 'Since',
                  value: user?.isAdmin == true ? 'Admin' : 'Buyer',
                  icon: Icons.verified_user_outlined,
                  color: tokens.inkMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2 && parts.first.isNotEmpty && parts.last.isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts.first.isEmpty
        ? 'V'
        : parts.first.substring(0, 1).toUpperCase();
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Column(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
          child: Icon(icon, size: 22, color: color),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          value,
          style: context.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: tokens.ink,
          ),
        ),
        Text(
          label,
          style: context.textTheme.labelMedium?.copyWith(
            color: tokens.inkMuted,
          ),
        ),
      ],
    );
  }
}

class _ProfileStatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      height: 56,
      width: 1,
      color: tokens.border,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.favCount, required this.ordersCount});

  final int favCount;
  final int ordersCount;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: _QuickActionCard(
              icon: Icons.favorite_border_rounded,
              activeIcon: Icons.favorite_rounded,
              label: 'Saved Pieces',
              subtitle: '$favCount items',
              color: tokens.badgeAlert,
              onTap: () => context.push(AppRoutes.buyerFavorites),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _QuickActionCard(
              icon: Icons.shopping_bag_outlined,
              activeIcon: Icons.shopping_bag_rounded,
              label: 'My Orders',
              subtitle: '$ordersCount orders',
              color: tokens.statusProgressFg,
              onTap: () => context.go(AppRoutes.buyerOrders),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final animationsEnabled =
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: tokens.border),
            boxShadow: [
              BoxShadow(
                color: tokens.ink.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: animationsEnabled
                    ? AnimatedSwitcher(
                        duration: AppMotion.resolve(context, AppMotion.medium),
                        transitionBuilder: (child, animation) {
                          return RotationTransition(
                            turns: Tween(
                              begin: 0.25,
                              end: 0.0,
                            ).animate(animation),
                            child: ScaleTransition(
                              scale: animation,
                              child: child,
                            ),
                          );
                        },
                        child: Icon(
                          icon,
                          key: ValueKey(icon),
                          size: 24,
                          color: color,
                        ),
                      )
                    : Icon(icon, size: 24, color: color),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                label,
                style: context.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: context.textTheme.bodySmall?.copyWith(
                  color: tokens.inkMuted,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsSections extends ConsumerWidget {
  const _SettingsSections({required this.user});

  final AppUser? user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;

    final sections = [
      _SettingsSection(
        title: 'Account',
        items: [
          _SettingsItem(
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
            title: 'Personal Info',
            subtitle: 'Name, email, phone',
            color: tokens.ink,
            onTap: user == null
                ? null
                : () => showProfileEditor(context, ref, user!),
          ),
          _SettingsItem(
            icon: Icons.lock_outline_rounded,
            activeIcon: Icons.lock_rounded,
            title: 'Reset Password',
            subtitle: 'Send a reset link to your email',
            color: tokens.statusProgressFg,
            onTap: user == null
                ? null
                : () => sendPasswordReset(context, ref, user!.email),
          ),
          if (user == null)
            _SettingsItem(
              icon: Icons.login_rounded,
              activeIcon: Icons.person_add_alt_1_rounded,
              title: 'Sign in or sign up',
              subtitle: 'Create an account to track your requests',
              color: tokens.ink,
              onTap: () => context.go(AppRoutes.login),
            ),
        ],
      ),
      _SettingsSection(
        title: 'Support',
        items: [
          _SettingsItem(
            icon: Icons.help_outline_rounded,
            activeIcon: Icons.help_rounded,
            title: 'Help Center',
            subtitle: 'FAQs, guides, contact us',
            color: tokens.ink,
            onTap: () => showOrderHelp(context),
          ),
          _SettingsItem(
            icon: Icons.article_outlined,
            activeIcon: Icons.article_rounded,
            title: 'Privacy and data',
            subtitle: 'What this app stores',
            color: tokens.inkMuted,
            onTap: () => showPrivacySummary(context),
          ),
        ],
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Column(children: sections.map((section) => section).toList()),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.items});

  final String title;
  final List<_SettingsItem> items;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xs,
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.xs,
          ),
          child: Text(
            title,
            style: context.textTheme.labelLarge?.copyWith(
              color: tokens.inkSubtle,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: tokens.border),
          ),
          child: Column(
            children: items.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;
              final isLast = index == items.length - 1;
              return Column(
                children: [
                  item,
                  if (!isLast)
                    Divider(
                      color: tokens.border,
                      height: 1,
                      indent: AppSpacing.lg,
                      endIndent: AppSpacing.xs,
                    ),
                ],
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

class _SettingsItem extends StatelessWidget {
  const _SettingsItem({
    required this.icon,
    required this.activeIcon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final animationsEnabled =
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: animationsEnabled
                    ? AnimatedSwitcher(
                        duration: AppMotion.resolve(context, AppMotion.medium),
                        transitionBuilder: (child, animation) {
                          return RotationTransition(
                            turns: Tween(
                              begin: 0.15,
                              end: 0.0,
                            ).animate(animation),
                            child: ScaleTransition(
                              scale: animation,
                              child: child,
                            ),
                          );
                        },
                        child: Icon(
                          icon,
                          key: ValueKey(icon),
                          size: 22,
                          color: color,
                        ),
                      )
                    : Icon(icon, size: 22, color: color),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: context.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: tokens.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: tokens.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              animationsEnabled
                  ? Icon(
                          Icons.chevron_right_rounded,
                          color: tokens.inkSubtle,
                          size: 22,
                        )
                        .animate(
                          onPlay: (controller) =>
                              controller.repeat(reverse: true),
                        )
                        .shimmer(
                          duration: Duration(milliseconds: 1800),
                          color: tokens.ink.withValues(alpha: 0.2),
                        )
                  : Icon(
                      Icons.chevron_right_rounded,
                      color: tokens.inkSubtle,
                      size: 22,
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
