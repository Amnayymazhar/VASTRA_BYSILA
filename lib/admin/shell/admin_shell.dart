import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/core/config/app_config.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_responsive.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/widgets/floating_pill_nav.dart';

class AdminShell extends StatelessWidget {
  const AdminShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  static const List<FloatingNavItem> _items = [
    FloatingNavItem(
      icon: Icons.insights_outlined,
      activeIcon: Icons.insights_rounded,
      label: 'Dashboard',
    ),
    FloatingNavItem(
      icon: Icons.inbox_outlined,
      activeIcon: Icons.inbox_rounded,
      label: 'Orders',
    ),
    FloatingNavItem(
      icon: Icons.checkroom_outlined,
      activeIcon: Icons.checkroom_rounded,
      label: 'Products',
    ),
    FloatingNavItem(
      icon: Icons.tune_outlined,
      activeIcon: Icons.tune_rounded,
      label: 'Settings',
    ),
  ];

  static const Set<String> _bottomNavLocations = {
    AppRoutes.adminDashboard,
    AppRoutes.adminOrders,
    AppRoutes.adminProducts,
    AppRoutes.adminSettings,
  };

  void _onSelect(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final responsive = AppResponsive.of(context);

    if (responsive.isTablet) {
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              _AdminSideNav(
                items: _items,
                currentIndex: navigationShell.currentIndex,
                expanded: responsive.isDesktop,
                onTap: _onSelect,
                onCreateOrder: () => context.push(AppRoutes.adminOrderForm),
              ),
              Expanded(child: navigationShell),
            ],
          ),
        ),
      );
    }

    final showBottomNav =
        _bottomNavLocations.contains(GoRouter.of(context).state.uri.path);

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          navigationShell,
          if (showBottomNav)
            Align(
              alignment: Alignment.bottomCenter,
              child: FloatingPillNav(
                items: _items,
                currentIndex: navigationShell.currentIndex,
                onTap: _onSelect,
              ),
            ),
        ],
      ),
    );
  }
}

class _AdminSideNav extends StatelessWidget {
  const _AdminSideNav({
    required this.items,
    required this.currentIndex,
    required this.expanded,
    required this.onTap,
    required this.onCreateOrder,
  });

  final List<FloatingNavItem> items;
  final int currentIndex;
  final bool expanded;
  final ValueChanged<int> onTap;
  final VoidCallback onCreateOrder;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final animationsEnabled =
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    final duration = AppMotion.resolve(context, AppMotion.medium);

    Widget content = AnimatedContainer(
      duration: duration,
      curve: AppMotion.easeOut,
      width: expanded ? 236 : 86,
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        0,
        AppSpacing.md,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: expanded ? AppSpacing.md : AppSpacing.sm,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: tokens.border),
        boxShadow: [
          BoxShadow(
            color: tokens.ink.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Studio brand header
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: expanded ? AppSpacing.sm : 0,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: tokens.bannerWarm,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Row(
              mainAxisAlignment:
                  expanded ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: tokens.accent,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    size: 18,
                    color: tokens.onAccent,
                  ),
                ),
                if (expanded) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppConfig.appName,
                          style: context.textTheme.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'Studio Admin',
                          style: context.textTheme.labelMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Expanded(
            child: ListView.separated(
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
              itemBuilder: (context, index) {
                final item = items[index];
                final active = index == currentIndex;
                return _SideNavItem(
                  item: item,
                  active: active,
                  expanded: expanded,
                  onTap: () => onTap(index),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Tooltip(
            message: 'New Manual Order',
            child: Material(
              color: tokens.accent,
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              child: InkWell(
                onTap: onCreateOrder,
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                child: SizedBox(
                  height: AppSpacing.minTouchTarget,
                  width: double.infinity,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_rounded, color: tokens.onAccent, size: 20),
                      if (expanded) ...[
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            'New Order',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.labelLarge?.copyWith(
                              color: tokens.onAccent,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (animationsEnabled) {
      content = content
          .animate()
          .fadeIn(duration: AppMotion.medium, curve: AppMotion.easeOut)
          .slideX(begin: -0.08, duration: AppMotion.medium, curve: AppMotion.easeOut);
    }
    return content;
  }
}

class _SideNavItem extends StatefulWidget {
  const _SideNavItem({
    required this.item,
    required this.active,
    required this.expanded,
    required this.onTap,
  });

  final FloatingNavItem item;
  final bool active;
  final bool expanded;
  final VoidCallback onTap;

  @override
  State<_SideNavItem> createState() => _SideNavItemState();
}

class _SideNavItemState extends State<_SideNavItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final duration = AppMotion.resolve(context, AppMotion.fast);

    return Tooltip(
      message: widget.expanded ? '' : widget.item.label,
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: duration,
        curve: AppMotion.easeOut,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            child: AnimatedContainer(
              duration: duration,
              curve: AppMotion.easeOut,
              height: AppSpacing.minTouchTarget,
              padding: EdgeInsets.symmetric(
                horizontal: widget.expanded ? AppSpacing.sm : 0,
              ),
              decoration: BoxDecoration(
                color: widget.active ? tokens.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: Row(
                mainAxisAlignment: widget.expanded
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: [
                  Icon(
                    widget.active ? widget.item.activeIcon : widget.item.icon,
                    size: 20,
                    color: widget.active ? tokens.onAccent : tokens.inkMuted,
                  ),
                  if (widget.expanded) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        widget.item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.labelLarge?.copyWith(
                          color: widget.active ? tokens.onAccent : tokens.ink,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
