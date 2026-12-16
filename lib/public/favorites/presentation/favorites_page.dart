import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_responsive.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/widgets/empty_state.dart';
import 'package:vastra_bysila/core/widgets/icon_square_button.dart';
import 'package:vastra_bysila/core/widgets/skeleton_loader.dart';
import 'package:vastra_bysila/public/catalog/application/catalog_controller.dart';
import 'package:vastra_bysila/public/catalog/presentation/widgets/product_grid_card.dart';

/// Shows products the buyer has saved during this app session.
class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final responsive = AppResponsive.of(context);
    final productsAsync = ref.watch(catalogProductsProvider);
    final favIds = ref.watch(favoritesProvider);

    return Scaffold(
      backgroundColor: context.tokens.background,
      body: SafeArea(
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
                    tooltip: 'Back',
                    onPressed: () => context.pop(),
                  ),
                  Expanded(
                    child: Text(
                      'Saved Pieces',
                      style: context.textTheme.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.minTouchTarget),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  Widget scrollableMessage(Widget child) => ListView(
                    // Keep pull-to-refresh available even when there are no items.
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(height: constraints.maxHeight, child: child),
                    ],
                  );

                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(catalogProductsProvider);
                      await ref.read(catalogProductsProvider.future);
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
                          title: 'Could not load saved pieces',
                          message: err.toString(),
                        ),
                      ),
                      data: (products) {
                        final saved = products
                            .where((p) => favIds.contains(p.id))
                            .toList();
                        if (saved.isEmpty) {
                          return scrollableMessage(
                            EmptyState(
                              icon: Icons.favorite_border,
                              title: 'No saved pieces yet',
                              message: 'Tap the heart on a garment to save it during this app session.',
                              actionLabel: 'Browse Catalog',
                              onAction: () =>
                                  context.go(AppRoutes.buyerCatalog),
                            ),
                          );
                        }
                        return GridView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(AppSpacing.md),
                          gridDelegate:
                              responsive.isDesktop
                                  ? const SliverGridDelegateWithMaxCrossAxisExtent(
                                      maxCrossAxisExtent: 260,
                                      crossAxisSpacing: AppSpacing.sm,
                                      mainAxisSpacing: AppSpacing.md,
                                      mainAxisExtent: 350,
                                    )
                                  : const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      crossAxisSpacing: AppSpacing.sm,
                                      mainAxisSpacing: AppSpacing.md,
                                      mainAxisExtent: 270,
                                    ),
                          itemCount: saved.length,
                          itemBuilder: (_, index) => ProductGridCard(
                            product: saved[index],
                            heroPrefix: 'fav',
                          ),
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
