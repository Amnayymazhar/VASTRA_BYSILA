import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/theme/app_responsive.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/utils/formatters.dart';
import 'package:vastra_bysila/core/widgets/demo_image.dart';
import 'package:vastra_bysila/public/catalog/application/catalog_controller.dart';
import 'package:vastra_bysila/shared/models/product.dart';

class ProductGridCard extends ConsumerWidget {
  const ProductGridCard({
    super.key,
    required this.product,
    this.heroPrefix = 'catalog',
    this.animate = true,
    this.index = 0,
  });

  final Product product;
  final String heroPrefix;
  final bool animate;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final isDesktop = AppResponsive.of(context).isDesktop;
    final favorites = ref.watch(favoritesProvider);
    final isFav = favorites.contains(product.id);
    final animationsEnabled = !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

    final card = GestureDetector(
      onTap: () => context.push('/buyer/catalog/${product.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image area with fixed height - responsive to container
          SizedBox(
            height: isDesktop ? 252 : 200,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Hero(
                    tag: '$heroPrefix-hero-${product.id}',
                    flightShuttleBuilder: (
                      flightContext,
                      animation,
                      flightDirection,
                      fromHeroContext,
                      toHeroContext,
                    ) {
                      return toHeroContext.widget;
                    },
                    child: DemoImage(
                      silhouette: product.silhouette,
                      imageAsset: product.imageAsset,
                      radius: AppSpacing.radiusLg,
                      backgroundColor: tokens.surfaceSubtle,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                // Favorite button
                Positioned(
                  top: AppSpacing.xs,
                  right: AppSpacing.xs,
                  child: Semantics(
                    button: true,
                    label: isFav
                        ? 'Remove ${product.name} from favorites'
                        : 'Save ${product.name} to favorites',
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => ref
                            .read(favoritesProvider.notifier)
                            .toggle(product.id),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        child: AnimatedContainer(
                          duration: AppMotion.resolve(context, AppMotion.fast),
                          curve: AppMotion.easeOut,
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: tokens.surface.withValues(alpha: 0.95),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: tokens.ink.withValues(alpha: 0.08),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: animationsEnabled
                              ? AnimatedSwitcher(
                                  duration: AppMotion.resolve(context, AppMotion.medium),
                                  transitionBuilder: (child, animation) {
                                    return ScaleTransition(
                                      scale: animation,
                                      child: RotationTransition(
                                        turns: Tween(begin: 0.25, end: 0.0).animate(animation),
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: Icon(
                                    isFav ? Icons.favorite : Icons.favorite_border,
                                    key: ValueKey(isFav),
                                    size: 18,
                                    color: isFav ? tokens.badgeAlert : tokens.ink,
                                  ),
                                )
                              : Icon(
                                  isFav ? Icons.favorite : Icons.favorite_border,
                                  size: 18,
                                  color: isFav ? tokens.badgeAlert : tokens.ink,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
                // Badge
                if (product.badge != null)
                  Positioned(
                    left: AppSpacing.xs,
                    bottom: AppSpacing.xs,
                    child: AnimatedContainer(
                      duration: AppMotion.resolve(context, AppMotion.medium),
                      curve: AppMotion.easeOut,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xxs,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            tokens.badgeAlert.withValues(alpha: 0.95),
                            tokens.badgeAlert,
                          ],
                        ),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusPill),
                        boxShadow: [
                          BoxShadow(
                            color: tokens.badgeAlert.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        product.badge!,
                        style: context.textTheme.labelMedium?.copyWith(
                          color: tokens.onAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Text area - flexible, takes remaining space
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // Product name
                  Text(
                    product.name,
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: tokens.inkMuted,
                      height: 1.1,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  // Price with strikethrough if compareAtPrice exists
                  if (product.compareAtPrice != null)
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            AppFormatters.currency(product.compareAtPrice!),
                            style: context.textTheme.labelMedium?.copyWith(
                              decoration: TextDecoration.lineThrough,
                              color: tokens.inkSubtle,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                        Text(
                          AppFormatters.currency(product.basePrice),
                          style: context.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: tokens.ink,
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      AppFormatters.currency(product.basePrice),
                      style: context.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    // Apply entrance animations if enabled
    if (!animate || !animationsEnabled) return card;
    if (index >= 8) return card; // Only animate first 8 items

    return Animate(
      effects: [
        FadeEffect(
          delay: Duration(milliseconds: 100 + index * 80),
          duration: AppMotion.resolve(context, AppMotion.medium),
          curve: AppMotion.easeOut,
        ),
        SlideEffect(
          begin: const Offset(0, 0.15),
          end: Offset.zero,
          delay: Duration(milliseconds: 100 + index * 80),
          duration: AppMotion.resolve(context, AppMotion.medium),
          curve: AppMotion.easeOutQuart,
        ),
        ScaleEffect(
          begin: const Offset(0.95, 0.95),
          end: const Offset(1.0, 1.0),
          delay: Duration(milliseconds: 100 + index * 80),
          duration: AppMotion.resolve(context, AppMotion.medium),
          curve: AppMotion.easeOutQuart,
        ),
      ],
      child: card,
    );
  }
}