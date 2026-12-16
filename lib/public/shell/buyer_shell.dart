import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/core/config/app_config.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/theme/app_responsive.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/widgets/floating_pill_nav.dart';

/// Keeps buyer navigation visible while switching between the main sections.
class BuyerShell extends StatelessWidget {
  const BuyerShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  static const List<FloatingNavItem> _items = [
    FloatingNavItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    FloatingNavItem(
      icon: Icons.grid_view_outlined,
      activeIcon: Icons.grid_view_rounded,
      label: 'Explore',
    ),
    FloatingNavItem(
      icon: Icons.shopping_bag_outlined,
      activeIcon: Icons.shopping_bag_rounded,
      label: 'Bag',
    ),
    FloatingNavItem(
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      label: 'Orders',
    ),
    FloatingNavItem(
      icon: Icons.person_outline,
      activeIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  void _onTap(int index) {
    // Tapping the active tab returns it to its starting page.
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final responsive = AppResponsive.of(context);

    // Wider screens use a persistent side rail instead of a bottom bar.
    if (responsive.isTablet) {
      final tokens = context.tokens;
      final expanded = responsive.isDesktop;
      return Scaffold(
        body: SafeArea(
          child: Row(
            children: [
              AnimatedContainer(
                duration: AppMotion.resolve(context, AppMotion.medium),
                curve: AppMotion.easeOut,
                width: expanded ? 224 : 84,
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
                ),
                child: Column(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: expanded ? AppSpacing.sm : 0,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.bannerWarm,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                      ),
                      child: Row(
                        mainAxisAlignment: expanded
                            ? MainAxisAlignment.start
                            : MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: tokens.accent,
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusSm),
                            ),
                            child: Icon(
                              Icons.checkroom_rounded,
                              size: 18,
                              color: tokens.onAccent,
                            ),
                          ),
                          if (expanded) ...[
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                AppConfig.appName,
                                style: context.textTheme.titleMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Expanded(
                      child: ListView.separated(
                        itemCount: _items.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.xs),
                        itemBuilder: (context, index) {
                          final item = _items[index];
                          final active = index == navigationShell.currentIndex;
                          return Tooltip(
                            message: expanded ? '' : item.label,
                            child: InkWell(
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusMd),
                              onTap: () => _onTap(index),
                              child: AnimatedContainer(
                                duration:
                                    AppMotion.resolve(context, AppMotion.fast),
                                height: AppSpacing.minTouchTarget,
                                padding: EdgeInsets.symmetric(
                                  horizontal: expanded ? AppSpacing.sm : 0,
                                ),
                                decoration: BoxDecoration(
                                  color: active
                                      ? tokens.accent
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusMd),
                                ),
                                child: Row(
                                  mainAxisAlignment: expanded
                                      ? MainAxisAlignment.start
                                      : MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      active ? item.activeIcon : item.icon,
                                      size: 20,
                                      color: active
                                          ? tokens.onAccent
                                          : tokens.inkMuted,
                                    ),
                                    if (expanded) ...[
                                      const SizedBox(width: AppSpacing.sm),
                                      Expanded(
                                        child: Text(
                                          item.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: context.textTheme.labelLarge
                                              ?.copyWith(
                                            color: active
                                                ? tokens.onAccent
                                                : tokens.ink,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1440),
                    child: navigationShell,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          navigationShell,
          Align(
            alignment: Alignment.bottomCenter,
            child: FloatingPillNav(
              items: _items,
              currentIndex: navigationShell.currentIndex,
              onTap: _onTap,
            ),
          ),
        ],
      ),
    );
  }
}
