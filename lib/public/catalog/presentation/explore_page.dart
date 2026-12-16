import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_responsive.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/widgets/empty_state.dart';
import 'package:vastra_bysila/core/widgets/icon_square_button.dart';
import 'package:vastra_bysila/core/widgets/skeleton_loader.dart';
import 'package:vastra_bysila/public/catalog/application/catalog_controller.dart';
import 'package:vastra_bysila/public/catalog/presentation/widgets/product_grid_card.dart';
import 'package:vastra_bysila/public/orders/application/buyer_orders_controller.dart';

/// Lets buyers search and filter the full product catalog.
class ExplorePage extends ConsumerWidget {
  const ExplorePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final responsive = AppResponsive.of(context);
    final productsAsync = ref.watch(filteredCatalogProvider);
    final categoriesAsync = ref.watch(catalogCategoriesProvider);
    final selectedCategory = ref.watch(catalogCategoryProvider);
    final ordersCount = ref.watch(buyerOrdersProvider).valueOrNull?.length ?? 0;
    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  IconSquareButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Back to Home',
                    onPressed: () => context.go(AppRoutes.buyerCatalog),
                  ),
                  Expanded(
                    child: Text(
                      selectedCategory == 'All'
                          ? 'All Pieces'
                          : selectedCategory,
                      style: context.textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  IconSquareButton(
                    icon: Icons.favorite_border,
                    tooltip: 'Saved pieces',
                    onPressed: () => context.push(AppRoutes.buyerFavorites),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  IconSquareButton(
                    icon: Icons.shopping_bag_outlined,
                    tooltip: 'My orders',
                    badgeCount: ordersCount,
                    onPressed: () => context.go(AppRoutes.buyerOrders),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (v) =>
                          ref.read(catalogSearchProvider.notifier).state = v,
                      decoration: InputDecoration(
                        hintText: 'Search styles, fabrics...',
                        hintStyle: context.textTheme.bodyMedium?.copyWith(
                          color: tokens.inkSubtle,
                        ),
                        prefixIcon: Icon(Icons.search, color: tokens.inkMuted),
                        filled: true,
                        fillColor: tokens.surfaceSubtle,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusMd,
                          ),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusMd,
                          ),
                          borderSide: BorderSide(color: tokens.ink),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  IconSquareButton(
                    icon: Icons.tune_rounded,
                    tooltip: 'Reset filters',
                    backgroundColor: tokens.accent,
                    foregroundColor: tokens.onAccent,
                    onPressed: () {
                      ref.read(catalogSearchProvider.notifier).state = '';
                      ref.read(catalogCategoryProvider.notifier).state = 'All';
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            categoriesAsync.when(
              data: (categories) => SizedBox(
                height: 44,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    final selected = cat == selectedCategory;
                    return InkWell(
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                      onTap: () =>
                          ref.read(catalogCategoryProvider.notifier).state =
                              cat,
                      child: AnimatedContainer(
                        duration: AppMotion.resolve(context, AppMotion.fast),
                        curve: AppMotion.easeOut,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected
                              ? tokens.accent
                              : tokens.surfaceSubtle,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusPill,
                          ),
                        ),
                        child: Text(
                          cat,
                          style: context.textTheme.labelMedium?.copyWith(
                            color: selected ? tokens.onAccent : tokens.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              loading: () => const SizedBox(height: 44),
              error: (_, _) => const SizedBox.shrink(),
            ),
            const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  Widget scrollableMessage(Widget child) => ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(height: constraints.maxHeight, child: child),
                    ],
                  );

                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(catalogProductsProvider);
                      ref.invalidate(catalogCategoriesProvider);
                      ref.invalidate(buyerOrdersProvider);
                      await Future.wait([
                        ref.read(catalogProductsProvider.future),
                        ref.read(catalogCategoriesProvider.future),
                        ref.read(buyerOrdersProvider.future),
                      ]);
                    },
                    child: productsAsync.when(
                      loading: () => ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(AppSpacing.md),
                        itemCount: 4,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (_, _) => const SkeletonBox(height: 88),
                      ),
                      error: (err, _) => scrollableMessage(
                        EmptyState(
                          icon: Icons.error_outline,
                          title: 'Could not load catalog',
                          message: err.toString(),
                        ),
                      ),
                      data: (products) {
                        if (products.isEmpty) {
                          return scrollableMessage(
                            EmptyState(
                              icon: Icons.checkroom_outlined,
                              title: 'No matching garments',
                              message: 'Try clearing your search or switching category.',
                              actionLabel: 'Show all',
                              onAction: () {
                                ref.read(catalogSearchProvider.notifier).state =
                                    '';
                                ref
                                        .read(catalogCategoryProvider.notifier)
                                        .state =
                                    'All';
                              },
                            ),
                          );
                        }
                        return GridView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.xs,
                            AppSpacing.md,
                            AppSpacing.floatingNavClearance,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent:
                                    responsive.isDesktop ? 260 : 180,
                                crossAxisSpacing: AppSpacing.sm,
                                mainAxisSpacing: AppSpacing.md,
                                mainAxisExtent:
                                    responsive.isDesktop ? 350 : 270,
                              ),
                          itemCount: products.length,
                          itemBuilder: (context, index) {
                            final disableAnim =
                                MediaQuery.maybeDisableAnimationsOf(context) ??
                                false;
                            final card = ProductGridCard(
                              product: products[index],
                              heroPrefix: 'explore',
                            );
                            if (disableAnim || index >= 6) return card;
                            return Animate(
                              effects: [
                                FadeEffect(
                                  delay: AppMotion.staggerStep * index,
                                  duration: AppMotion.medium,
                                  curve: AppMotion.easeOut,
                                ),
                                SlideEffect(
                                  begin: const Offset(0, 0.05),
                                  end: Offset.zero,
                                  delay: AppMotion.staggerStep * index,
                                  duration: AppMotion.medium,
                                  curve: AppMotion.easeOutQuart,
                                ),
                              ],
                              child: card,
                            );
                          },
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
