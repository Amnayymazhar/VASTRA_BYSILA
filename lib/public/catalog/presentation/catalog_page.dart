import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/core/config/app_config.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_responsive.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/widgets/app_button.dart';
import 'package:vastra_bysila/core/widgets/demo_image.dart';
import 'package:vastra_bysila/core/widgets/empty_state.dart';
import 'package:vastra_bysila/core/widgets/icon_square_button.dart';
import 'package:vastra_bysila/core/widgets/section_header.dart';
import 'package:vastra_bysila/core/widgets/skeleton_loader.dart';
import 'package:vastra_bysila/core/content/editorial_assets.dart';
import 'package:vastra_bysila/public/catalog/application/catalog_controller.dart';
import 'package:vastra_bysila/public/catalog/presentation/widgets/product_grid_card.dart';
import 'package:vastra_bysila/public/orders/application/buyer_orders_controller.dart';
import 'package:vastra_bysila/shared/models/product.dart';

class CatalogPage extends ConsumerWidget {
  const CatalogPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final responsive = AppResponsive.of(context);
    final trendingAsync = ref.watch(homeTrendingProvider);
    final tokens = context.tokens;
    final animationsEnabled =
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

    Widget buildAnimatedSection({
      required Duration delay,
      required Widget child,
      required List<Effect<dynamic>> effects,
    }) {
      if (!animationsEnabled) return child;
      final newEffects = <Effect<dynamic>>[];
      for (final e in effects) {
        if (e is FadeEffect) {
          newEffects.add(
            FadeEffect(
              delay: delay + (e.delay ?? Duration.zero),
              duration: e.duration,
              curve: e.curve,
            ),
          );
        } else if (e is SlideEffect) {
          newEffects.add(
            SlideEffect(
              delay: delay + (e.delay ?? Duration.zero),
              begin: e.begin,
              end: e.end,
              duration: e.duration,
              curve: e.curve,
            ),
          );
        } else if (e is ScaleEffect) {
          newEffects.add(
            ScaleEffect(
              delay: delay + (e.delay ?? Duration.zero),
              begin: e.begin,
              end: e.end,
              duration: e.duration,
              curve: e.curve,
            ),
          );
        } else {
          newEffects.add(e);
        }
      }
      return Animate(effects: newEffects, child: child);
    }

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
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
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Header with logo and actions
              SliverToBoxAdapter(
                child: buildAnimatedSection(
                  delay: const Duration(milliseconds: 100),
                  child: const _HomeHeader(),
                  effects: [
                    FadeEffect(
                      duration: AppMotion.medium,
                      curve: AppMotion.easeOut,
                    ),
                    SlideEffect(
                      begin: const Offset(0, -0.2),
                      end: Offset.zero,
                      duration: AppMotion.medium,
                      curve: AppMotion.easeOut,
                    ),
                  ],
                ),
              ),
              // Search row
              SliverToBoxAdapter(
                child: buildAnimatedSection(
                  delay: const Duration(milliseconds: 180),
                  child: const _SearchRow(),
                  effects: [
                    FadeEffect(
                      duration: AppMotion.medium,
                      curve: AppMotion.easeOut,
                    ),
                    SlideEffect(
                      begin: const Offset(0, 0.15),
                      end: Offset.zero,
                      duration: AppMotion.medium,
                      curve: AppMotion.easeOut,
                    ),
                  ],
                ),
              ),
              // Hero banner
              SliverToBoxAdapter(
                child: buildAnimatedSection(
                  delay: const Duration(milliseconds: 340),
                  child: const CatalogHeroBanner(),
                  effects: [
                    FadeEffect(
                      duration: AppMotion.slow,
                      curve: AppMotion.easeOut,
                    ),
                    SlideEffect(
                      begin: const Offset(0, 0.1),
                      end: Offset.zero,
                      duration: AppMotion.slow,
                      curve: AppMotion.easeOut,
                    ),
                    ScaleEffect(
                      begin: const Offset(0.98, 0.98),
                      end: const Offset(1.0, 1.0),
                      duration: AppMotion.slow,
                      curve: AppMotion.easeOut,
                    ),
                  ],
                ),
              ),
              SliverToBoxAdapter(
                child: buildAnimatedSection(
                  delay: const Duration(milliseconds: 420),
                  child: const _CategoryStrip(),
                  effects: [
                    FadeEffect(
                      duration: AppMotion.medium,
                      curve: AppMotion.easeOut,
                    ),
                    SlideEffect(
                      begin: const Offset(0, 0.15),
                      end: Offset.zero,
                      duration: AppMotion.medium,
                      curve: AppMotion.easeOut,
                    ),
                  ],
                ),
              ),
              // Section header
              SliverToBoxAdapter(
                child: buildAnimatedSection(
                  delay: const Duration(milliseconds: 500),
                  child: SectionHeader(
                    title: 'Trending Now',
                    actionLabel: 'See all',
                    onAction: () {
                      ref.read(catalogCategoryProvider.notifier).state = 'All';
                      context.go(AppRoutes.buyerExplore);
                    },
                  ),
                  effects: [
                    FadeEffect(
                      duration: AppMotion.medium,
                      curve: AppMotion.easeOut,
                    ),
                    SlideEffect(
                      begin: const Offset(0.1, 0),
                      end: Offset.zero,
                      duration: AppMotion.medium,
                      curve: AppMotion.easeOut,
                    ),
                  ],
                ),
              ),
              // Product grid
              trendingAsync.when(
                loading: () => const SliverToBoxAdapter(
                  child: SizedBox(
                    height: 280,
                    child: SkeletonList(itemCount: 4),
                  ),
                ),
                error: (err, _) => SliverToBoxAdapter(
                  child: animationsEnabled
                      ? Animate(
                          effects: [
                            FadeEffect(duration: AppMotion.medium),
                            SlideEffect(
                              begin: const Offset(0, 0.1),
                              end: Offset.zero,
                              duration: AppMotion.medium,
                            ),
                          ],
                          child: EmptyState(
                            icon: Icons.error_outline,
                            title: 'Could not load catalog',
                            message: err.toString(),
                            actionLabel: 'Retry',
                            onAction: () =>
                                ref.invalidate(catalogProductsProvider),
                          ),
                        )
                      : EmptyState(
                          icon: Icons.error_outline,
                          title: 'Could not load catalog',
                          message: err.toString(),
                          actionLabel: 'Retry',
                          onAction: () =>
                              ref.invalidate(catalogProductsProvider),
                        ),
                ),
                data: (products) => SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: responsive.isDesktop ? 260 : 180,
                      crossAxisSpacing: AppSpacing.sm,
                      mainAxisSpacing: AppSpacing.md,
                      mainAxisExtent: responsive.isDesktop ? 350 : 270,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => ProductGridCard(
                        product: products[index],
                        heroPrefix: 'catalog',
                        animate: animationsEnabled,
                        index: index,
                      ),
                      childCount: products.length,
                    ),
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: _CategoryProducts()),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends ConsumerWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersCount = ref.watch(buyerOrdersProvider).valueOrNull?.length ?? 0;
    final favCount = ref.watch(favoritesProvider).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Text(
            AppConfig.appName,
            style: context.textTheme.displayLarge?.copyWith(
              fontSize: 30,
              letterSpacing: -1.3,
            ),
          ),
          const Spacer(),
          IconSquareButton(
            icon: Icons.favorite_border,
            tooltip: 'Saved pieces',
            showBadge: favCount > 0,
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
    );
  }
}

class _SearchRow extends ConsumerWidget {
  const _SearchRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: TextField(
        onChanged: (v) => ref.read(catalogSearchProvider.notifier).state = v,
        decoration: InputDecoration(
          hintText: 'Search custom pieces, fabrics...',
          hintStyle: context.textTheme.bodyMedium?.copyWith(
            color: tokens.inkSubtle,
          ),
          prefixIcon: Icon(Icons.search, color: tokens.inkMuted),
          suffixIcon: IconButton(
            tooltip: 'Open filters',
            onPressed: () => context.go(AppRoutes.buyerExplore),
            icon: Icon(Icons.tune_rounded, size: 20, color: tokens.inkMuted),
          ),
          filled: true,
          fillColor: tokens.surfaceSubtle,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            borderSide: BorderSide(color: tokens.ink),
          ),
        ),
      ),
    );
  }
}

class CatalogHeroBanner extends ConsumerWidget {
  const CatalogHeroBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final responsive = AppResponsive.of(context);
    final isWide = responsive.isDesktop;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final copyWidth = constraints.maxWidth * (isWide ? 0.52 : 0.72);
          final buttonWidth = isWide
              ? 216.0
              : responsive.isExtraNarrow
              ? 136.0
              : 156.0;

          return Container(
            constraints: BoxConstraints(minHeight: isWide ? 310 : 176),
            decoration: BoxDecoration(
              color: tokens.bannerWarm,
              borderRadius: BorderRadius.circular(
                isWide ? AppSpacing.radiusSheet : AppSpacing.radiusLg,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    EditorialAssets.heroBanner,
                    fit: BoxFit.cover,
                    alignment: Alignment.centerRight,
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          tokens.bannerWarm,
                          tokens.bannerWarm.withValues(
                            alpha: isWide ? 0.96 : 0.9,
                          ),
                          tokens.bannerWarm.withValues(
                            alpha: isWide ? 0.74 : 0.62,
                          ),
                          Colors.transparent,
                        ],
                        stops: isWide
                            ? const [0, 0.38, 0.68, 1]
                            : const [0, 0.48, 0.78, 1],
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.all(
                      isWide ? AppSpacing.xl : AppSpacing.md,
                    ),
                    child: SizedBox(
                      width: copyWidth,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.surface.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusPill,
                              ),
                              border: Border.all(
                                color: tokens.ink.withValues(alpha: 0.06),
                              ),
                            ),
                            child: Text(
                              isWide ? 'THE NEW SEASON' : 'NEW IN',
                              style: context.textTheme.labelMedium?.copyWith(
                                color: tokens.inkMuted,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ),
                          SizedBox(
                            height: isWide ? AppSpacing.md : AppSpacing.xs,
                          ),
                          Text(
                            isWide ? 'The Spring Edit' : 'Spring Essentials',
                            style: context.textTheme.titleLarge?.copyWith(
                              fontSize: isWide ? 40 : null,
                              height: 1.05,
                              letterSpacing: isWide ? -1.2 : null,
                              fontWeight: FontWeight.w700,
                              color: tokens.ink,
                            ),
                            maxLines:
                                isWide ||
                                    responsive.isCompact ||
                                    responsive.isLargeText
                                ? 2
                                : 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            isWide
                                ? 'Studio-made essentials, tailored and printed to order.'
                                : 'Custom tailored blanks ready for your studio brief.',
                            style: context.textTheme.bodyMedium?.copyWith(
                              fontSize: isWide ? 15 : 12,
                              height: 1.45,
                              color: tokens.inkMuted,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          SizedBox(
                            height: isWide ? AppSpacing.lg : AppSpacing.sm,
                          ),
                          SizedBox(
                            width: buttonWidth,
                            child: AppButton(
                              label: isWide
                                  ? 'Explore the collection'
                                  : 'Shop Now',
                              icon: Icons.arrow_forward_rounded,
                              onPressed: () {
                                ref
                                        .read(catalogCategoryProvider.notifier)
                                        .state =
                                    'All';
                                context.go(AppRoutes.buyerExplore);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (isWide)
                  Positioned(
                    right: AppSpacing.lg,
                    bottom: AppSpacing.lg,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.surface.withValues(alpha: 0.82),
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                        border: Border.all(
                          color: tokens.surface.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome_outlined,
                            size: 15,
                            color: tokens.ink,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            'MADE TO ORDER',
                            style: context.textTheme.labelMedium?.copyWith(
                              color: tokens.ink,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CategoryStrip extends ConsumerWidget {
  const _CategoryStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(catalogCategoriesProvider);
    final products = ref.watch(catalogProductsProvider).valueOrNull ?? const [];

    return categoriesAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (error, _) => Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Text(
          'Could not load categories: $error',
          style: context.textTheme.bodySmall?.copyWith(
            color: context.tokens.statusAlertFg,
          ),
        ),
      ),
      data: (categories) {
        final latestByCategory = <String, Product>{};
        final latestProducts =
            products.where((product) => product.isActive).toList()
              ..sort(compareNewestProducts);
        for (final product in latestProducts) {
          latestByCategory.putIfAbsent(product.category, () => product);
        }
        final visibleCategories = categories
            .where(latestByCategory.containsKey)
            .toList();
        if (visibleCategories.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            0,
          ),
          child: Column(
            children: [
              SectionHeader(
                title: 'Categories',
                actionLabel: 'See all',
                onAction: () => context.go(AppRoutes.buyerExplore),
              ),
              const SizedBox(height: AppSpacing.xs),
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: visibleCategories.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final category = visibleCategories[index];
                    final product = latestByCategory[category];
                    return InkWell(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      onTap: () {
                        ref.read(catalogCategoryProvider.notifier).state =
                            category;
                        context.go(AppRoutes.buyerExplore);
                      },
                      child: Column(
                        children: [
                          DemoImage(
                            silhouette:
                                product?.silhouette ?? GarmentSilhouette.shirt,
                            imageAsset: product?.imageAsset,
                            size: 64,
                            radius: AppSpacing.radiusMd,
                          ),
                          const SizedBox(height: AppSpacing.xxs + 2),
                          Text(
                            category,
                            style: context.textTheme.labelMedium?.copyWith(
                              color: context.tokens.ink,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CategoryProducts extends ConsumerWidget {
  const _CategoryProducts();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(catalogCategoriesProvider);
    final productsAsync = ref.watch(catalogProductsProvider);
    final responsive = AppResponsive.of(context);
    final animationsEnabled =
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

    if (categoriesAsync.hasError || productsAsync.hasError) {
      final error = categoriesAsync.error ?? productsAsync.error;
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Text(
          'Could not load products by category: $error',
          style: context.textTheme.bodySmall?.copyWith(
            color: context.tokens.statusAlertFg,
          ),
        ),
      );
    }
    if (categoriesAsync.isLoading || productsAsync.isLoading) {
      return const SizedBox.shrink();
    }

    final products = productsAsync.valueOrNull ?? const <Product>[];
    final sections = <Widget>[];
    for (final category in categoriesAsync.valueOrNull ?? const <String>[]) {
      final categoryProducts =
          products
              .where(
                (product) => product.isActive && product.category == category,
              )
              .toList()
            ..sort(compareNewestProducts);
      if (categoryProducts.isEmpty) continue;

      sections.add(
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: SectionHeader(
                  title: category,
                  actionLabel: 'See all',
                  onAction: () {
                    ref.read(catalogCategoryProvider.notifier).state = category;
                    context.go(AppRoutes.buyerExplore);
                  },
                ),
              ),
              SizedBox(
                height: responsive.isDesktop ? 350 : 270,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  scrollDirection: Axis.horizontal,
                  itemCount: categoryProducts.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (context, index) => SizedBox(
                    width: responsive.isDesktop ? 250 : 176,
                    child: ProductGridCard(
                      product: categoryProducts[index],
                      heroPrefix: 'category-$category',
                      animate: animationsEnabled,
                      index: index,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(children: sections);
  }
}
