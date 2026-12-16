import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/utils/formatters.dart';
import 'package:vastra_bysila/core/widgets/demo_image.dart';
import 'package:vastra_bysila/core/widgets/empty_state.dart' show EmptyState;
import 'package:vastra_bysila/core/widgets/icon_square_button.dart'
    show IconSquareButton;
import 'package:vastra_bysila/core/widgets/skeleton_loader.dart'
    show SkeletonBox;
import 'package:vastra_bysila/public/cart/application/cart_controller.dart';
import 'package:vastra_bysila/public/catalog/application/catalog_controller.dart'
    show favoritesProvider, catalogProductsProvider;
import 'package:vastra_bysila/shared/models/product.dart';
import 'package:vastra_bysila/shared/providers/repository_providers.dart';

final productDetailProvider = FutureProvider.family<Product?, String>((
  ref,
  id,
) async {
  return ref.read(productRepositoryProvider).getProductById(id);
});

/// Responsive metrics for this page, derived from the current screen size
/// and text scale so the layout adapts to small/large phones, landscape,
/// tablets and web instead of assuming one fixed viewport.
class _DetailLayout {
  const _DetailLayout({required this.screenSize, required this.textScale});

  final Size screenSize;
  final double textScale;

  factory _DetailLayout.of(BuildContext context) {
    return _DetailLayout(
      screenSize: MediaQuery.sizeOf(context),
      // scale(16) / 16 works for the standard linear text scaler.
      textScale: MediaQuery.textScalerOf(context).scale(16) / 16,
    );
  }

  bool get isCompactWidth => screenSize.width < 360;
  bool get isWide => screenSize.width >= 600;

  /// Landscape phones and short windows: height is the scarce axis.
  bool get isShortHeight => screenSize.height < 500;

  /// 844-pt portrait stays ~422 as before; short screens get a larger
  /// share of their height, and the result is clamped so the hero is
  /// never a sliver (tiny landscape) nor overwhelming (tablet/web).
  double get heroHeight {
    final fraction = isShortHeight ? 0.72 : 0.5;
    return (screenSize.height * fraction).clamp(260.0, 560.0).toDouble();
  }

  double get pagePadding {
    if (isCompactWidth) return AppSpacing.md;
    if (isWide) return AppSpacing.xl;
    return AppSpacing.lg;
  }

  /// Caps the text column on tablets/web so lines stay readable and the
  /// sheet/sticky bar don't stretch edge to edge.
  double get contentMaxWidth => isWide ? 680 : double.infinity;
}

class ProductDetailPage extends ConsumerStatefulWidget {
  const ProductDetailPage({super.key, required this.productId});

  final String productId;

  @override
  ConsumerState<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends ConsumerState<ProductDetailPage>
    with TickerProviderStateMixin {
  String? _selectedSize;
  int _galleryIndex = 0;
  bool _expanded = false;
  int _quantity = 1;
  bool _showStickyBar = false;

  late AnimationController _entranceController;
  late AnimationController _galleryController;
  late AnimationController _stickyBarController;
  late AnimationController _sizeSelectorController;
  late AnimationController _quantityController;
  late AnimationController _favoriteController;
  late AnimationController _cartController;
  late AnimationController _particleController;

  late Animation<double> _entranceFade;
  late Animation<Offset> _entranceSlide;
  late Animation<double> _stickyBarSlide;
  late Animation<double> _stickyBarFade;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: AppMotion.slow,
    );
    _galleryController = AnimationController(
      vsync: this,
      duration: AppMotion.medium,
    );
    _stickyBarController = AnimationController(
      vsync: this,
      duration: AppMotion.medium,
    );
    _sizeSelectorController = AnimationController(
      vsync: this,
      duration: AppMotion.fast,
    );
    _quantityController = AnimationController(
      vsync: this,
      duration: AppMotion.fast,
    );
    _favoriteController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _cartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _entranceFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: AppMotion.easeOut),
    );
    _entranceSlide =
        Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: AppMotion.easeOutQuart,
          ),
        );
    _stickyBarSlide = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _stickyBarController,
        curve: AppMotion.easeOutQuart,
      ),
    );
    _stickyBarFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _stickyBarController, curve: AppMotion.easeOut),
    );

    _entranceController.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _stickyBarController.forward();
    });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _galleryController.dispose();
    _stickyBarController.dispose();
    _sizeSelectorController.dispose();
    _quantityController.dispose();
    _favoriteController.dispose();
    _cartController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  void _onGalleryChanged(int index) {
    if (index != _galleryIndex) {
      _galleryController.forward(from: 0);
      setState(() => _galleryIndex = index);
    }
  }

  void _onSizeSelected(String size) {
    _sizeSelectorController.forward(from: 0);
    setState(() => _selectedSize = size);
    _triggerHapticFeedback();
  }

  void _onQuantityChanged(int delta) {
    final newQty = (_quantity + delta).clamp(1, 99);
    if (newQty != _quantity) {
      _quantityController.forward(from: 0);
      setState(() => _quantity = newQty);
      _triggerHapticFeedback();
    }
  }

  void _triggerHapticFeedback() {
    // Haptic feedback would be triggered here in a real app
  }

  void _addToCart(Product product) {
    final size = _selectedSize ?? product.availableSizes.first;
    ref
        .read(cartProvider.notifier)
        .addProduct(product: product, size: size, quantity: _quantity);
    _cartController.forward(from: 0);
    _particleController.forward(from: 0);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                'Added ${_quantity}x "${product.name}" to bag',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        margin: const EdgeInsets.all(AppSpacing.md),
        backgroundColor: context.tokens.ink,
        duration: const Duration(seconds: 2),
        action: SnackBarAction(
          label: 'View bag',
          textColor: context.tokens.onAccent,
          onPressed: () => context.go(AppRoutes.buyerBag),
        ),
      ),
    );

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _cartController.reverse();
    });
  }

  void _onScroll(ScrollNotification notification) {
    if (notification is ScrollUpdateNotification) {
      final offset = notification.metrics.pixels;
      final shouldShow = offset > 200;
      if (shouldShow != _showStickyBar) {
        setState(() => _showStickyBar = shouldShow);
      }
      // No per-notification setState: rebuilding the whole page on every
      // scroll frame caused jank, and the offset itself was unused.
    }
  }

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productDetailProvider(widget.productId));
    final tokens = context.tokens;
    final layout = _DetailLayout.of(context);
    final safeTop = MediaQuery.paddingOf(context).top;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final heroHeight = layout.heroHeight;

    Future<void> refreshProduct() async {
      ref.invalidate(productDetailProvider(widget.productId));
      ref.invalidate(catalogProductsProvider);
      await Future.wait([
        ref.read(productDetailProvider(widget.productId).future),
        ref.read(catalogProductsProvider.future),
      ]);
    }

    return Scaffold(
      backgroundColor: tokens.detailBackdrop,
      extendBodyBehindAppBar: true,
      body: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          _onScroll(notification);
          return true;
        },
        child: productAsync.when(
          loading: () =>
              SafeArea(child: _ProductDetailSkeleton(heroHeight: heroHeight)),
          error: (err, _) => SafeArea(
            child: RefreshIndicator(
              onRefresh: refreshProduct,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height,
                    child: EmptyState(
                      icon: Icons.error_outline,
                      title: 'Could not load garment',
                      message: err.toString(),
                      actionLabel: 'Retry',
                      onAction: () => ref.invalidate(
                        productDetailProvider(widget.productId),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          data: (product) {
            if (product == null) {
              return const SafeArea(
                child: EmptyState(
                  icon: Icons.checkroom_outlined,
                  title: 'Garment not found',
                  message: 'This piece is no longer in the studio catalog.',
                ),
              );
            }

            final gallery = product.effectiveGallery;
            final activeSize = _selectedSize ?? product.availableSizes.first;
            final isFav = ref.watch(favoritesProvider).contains(product.id);

            return Stack(
              children: [
                // Main scrollable content
                RefreshIndicator(
                  onRefresh: refreshProduct,
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    slivers: [
                      // Hero Gallery Section
                      SliverAppBar(
                        expandedHeight: heroHeight + safeTop,
                        pinned: false,
                        stretch: true,
                        backgroundColor: tokens.detailBackdrop,
                        surfaceTintColor: Colors.transparent,
                        elevation: 0,
                        scrolledUnderElevation: 0,
                        leading: SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: AppSpacing.md,
                              top: AppSpacing.xs,
                            ),
                            child: _AnimatedBackButton(
                              onPressed: () => context.pop(),
                            ),
                          ),
                        ),
                        actions: [
                          SafeArea(
                            bottom: false,
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: AppSpacing.md,
                                top: AppSpacing.xs,
                              ),
                              child: Row(
                                children: [
                                  _AnimatedIconButton(
                                    icon: isFav
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    tooltip: 'Toggle favorite',
                                    foregroundColor: isFav
                                        ? tokens.badgeAlert
                                        : tokens.ink,
                                    onPressed: () {
                                      _favoriteController.forward(from: 0);
                                      ref
                                          .read(favoritesProvider.notifier)
                                          .toggle(product.id);
                                    },
                                    delay: const Duration(milliseconds: 100),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  _AnimatedIconButton(
                                    icon: Icons.share_rounded,
                                    tooltip: 'Share',
                                    onPressed: () {
                                      // Share functionality
                                    },
                                    delay: const Duration(milliseconds: 200),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        flexibleSpace: FlexibleSpaceBar(
                          stretchModes: const [
                            StretchMode.zoomBackground,
                            StretchMode.blurBackground,
                          ],
                          background: _ImmersiveHeroGallery(
                            product: product,
                            gallery: gallery,
                            galleryIndex: _galleryIndex,
                            onGalleryChanged: _onGalleryChanged,
                            tokens: tokens,
                            galleryController: _galleryController,
                            heroHeight: heroHeight,
                          ),
                        ),
                      ),

                      // Product Details Bottom Sheet
                      SliverToBoxAdapter(
                        child: FadeTransition(
                          opacity: _entranceFade,
                          child: SlideTransition(
                            position: _entranceSlide,
                            child: _ProductDetailBottomSheet(
                              product: product,
                              activeSize: activeSize,
                              expanded: _expanded,
                              quantity: _quantity,
                              isFav: isFav,
                              onSelectSize: _onSizeSelected,
                              onToggleExpand: () =>
                                  setState(() => _expanded = !_expanded),
                              onQuantityChanged: _onQuantityChanged,
                              onAddToCart: () => _addToCart(product),
                              onToggleFavorite: () => ref
                                  .read(favoritesProvider.notifier)
                                  .toggle(product.id),
                              tokens: tokens,
                              layout: layout,
                              sizeSelectorController: _sizeSelectorController,
                              quantityController: _quantityController,
                              cartController: _cartController,
                            ),
                          ),
                        ),
                      ),

                      // Related Products
                      SliverToBoxAdapter(
                        child: FadeTransition(
                          opacity: _entranceFade,
                          child: SlideTransition(
                            position: _entranceSlide,
                            child: _RelatedProductsSection(product: product),
                          ),
                        ),
                      ),

                      // Clears the sticky bar (~88pt + home-indicator inset)
                      // without assuming a fixed bar height on every device.
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: AppSpacing.xxxl + AppSpacing.xl + safeBottom,
                        ),
                      ),
                    ],
                  ),
                ),

                // Sticky Bottom Bar (appears on scroll)
                AnimatedBuilder(
                  animation: Listenable.merge([
                    _stickyBarController,
                    _stickyBarSlide,
                    _stickyBarFade,
                  ]),
                  builder: (context, _) {
                    return Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Transform.translate(
                        offset: Offset(0, _stickyBarSlide.value * 100),
                        child: Opacity(
                          opacity:
                              _stickyBarFade.value *
                              (_showStickyBar ? 1.0 : 0.0),
                          child: IgnorePointer(
                            ignoring: !_showStickyBar,
                            child: _StickyOrderBar(
                              product: productAsync.value!,
                              selectedSize:
                                  _selectedSize ??
                                  productAsync.value!.availableSizes.first,
                              quantity: _quantity,
                              onQuantityChanged: _onQuantityChanged,
                              onAddToCart: () =>
                                  _addToCart(productAsync.value!),
                              tokens: tokens,
                              layout: layout,
                              cartController: _cartController,
                              quantityController: _quantityController,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),

                // Floating Particles on Add to Cart
                AnimatedBuilder(
                  animation: _particleController,
                  builder: (context, _) {
                    if (_particleController.value == 0) {
                      return const SizedBox.shrink();
                    }
                    return _ParticleBurst(
                      controller: _particleController,
                      color: tokens.accent,
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ==================== ANIMATED BACK BUTTON ====================

class _AnimatedBackButton extends StatelessWidget {
  const _AnimatedBackButton({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: AppMotion.medium,
      curve: AppMotion.easeOutQuart,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(-30 * (1 - value), 0),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: IconSquareButton(
        icon: Icons.arrow_back_rounded,
        tooltip: 'Back',
        onPressed: onPressed,
      ),
    );
  }
}

// ==================== ANIMATED ICON BUTTON ====================

class _AnimatedIconButton extends StatefulWidget {
  const _AnimatedIconButton({
    required this.icon,
    required this.tooltip,
    this.foregroundColor,
    required this.onPressed,
    this.delay = Duration.zero,
  });

  final IconData icon;
  final String tooltip;
  final Color? foregroundColor;
  final VoidCallback onPressed;
  final Duration delay;

  @override
  State<_AnimatedIconButton> createState() => _AnimatedIconButtonState();
}

class _AnimatedIconButtonState extends State<_AnimatedIconButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.medium);
    _scale = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: AppMotion.easeOutQuart),
    );
    _fade = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: AppMotion.easeOut));
    _slide = Tween<Offset>(begin: const Offset(0.4, 0), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _controller, curve: AppMotion.easeOutQuart),
        );

    Future.delayed(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _slide,
          child: IconSquareButton(
            icon: widget.icon,
            tooltip: widget.tooltip,
            foregroundColor: widget.foregroundColor,
            onPressed: widget.onPressed,
          ),
        ),
      ),
    );
  }
}

// ==================== IMMERSIVE HERO GALLERY ====================

class _ImmersiveHeroGallery extends StatelessWidget {
  const _ImmersiveHeroGallery({
    required this.product,
    required this.gallery,
    required this.galleryIndex,
    required this.onGalleryChanged,
    required this.tokens,
    required this.galleryController,
    required this.heroHeight,
  });

  final Product product;
  final List<String> gallery;
  final int galleryIndex;
  final ValueChanged<int> onGalleryChanged;
  final AppTokens tokens;
  final AnimationController galleryController;
  final double heroHeight;

  @override
  Widget build(BuildContext context) {
    // Short hero (landscape / small phones): drop decorative overlays that
    // would collide with the counter, dots and swipe hint.
    final shortHero = heroHeight < 340;
    final compactDots = gallery.length > 6;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Main Gallery PageView
        PageView.builder(
          scrollDirection: Axis.vertical,
          itemCount: gallery.isEmpty ? 1 : gallery.length,
          onPageChanged: onGalleryChanged,
          physics: const ClampingScrollPhysics(),
          itemBuilder: (context, index) {
            final asset = gallery.isEmpty ? null : gallery[index];
            final isFirst = index == 0;

            return AnimatedBuilder(
              animation: galleryController,
              builder: (context, child) {
                final slideValue = galleryController.value;
                return Transform.translate(
                  offset: Offset(
                    0,
                    slideValue * 30 * (index == galleryIndex ? -1 : 1),
                  ),
                  child: Opacity(
                    opacity: index == galleryIndex ? 1.0 : 0.0,
                    child: child,
                  ),
                );
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Background color wash
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          tokens.detailBackdrop,
                          tokens.detailBackdrop.withValues(alpha: 0.8),
                          tokens.surfaceSubtle,
                        ],
                      ),
                    ),
                  ),

                  // Product Image with Hero Animation
                  Center(
                    child: Hero(
                      tag: 'product-hero-${product.id}',
                      flightShuttleBuilder:
                          (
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
                        imageAsset: asset,
                        backgroundColor: tokens.detailBackdrop,
                        radius: 0,
                        fit: BoxFit.contain,
                        width: double.infinity,
                        height: double.infinity,
                      ),
                    ),
                  ),

                  // Parallax Floating Elements (hidden on short heroes,
                  // where the circles would overflow the visible area)
                  if (isFirst && !shortHero) _ParallaxElements(tokens: tokens),
                ],
              ),
            );
          },
        ),

        // Top Gradient Overlay
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Container(
              height: MediaQuery.paddingOf(context).top + 100,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    tokens.detailBackdrop.withValues(alpha: 0.7),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),

        // Page Indicator Dots (Vertical on Right)
        if (gallery.length > 1)
          Positioned(
            right: AppSpacing.lg,
            top: MediaQuery.paddingOf(context).top + 80,
            bottom: 80,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(gallery.length, (index) {
                  final active = index == galleryIndex;
                  return AnimatedContainer(
                    duration: AppMotion.fast,
                    curve: AppMotion.easeOut,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    width: 5,
                    height: active
                        ? (compactDots ? 16 : 24)
                        : (compactDots ? 5 : 6),
                    decoration: BoxDecoration(
                      color: active
                          ? tokens.ink
                          : tokens.surface.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                      boxShadow: active
                          ? [
                              BoxShadow(
                                color: tokens.ink.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                  );
                }),
              ),
            ),
          ),

        // Gallery Counter
        if (gallery.length > 1)
          Positioned(
            bottom: AppSpacing.xl,
            left: 0,
            right: 0,
            child: Center(
              child: AnimatedSwitcher(
                duration: AppMotion.medium,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(scale: animation, child: child),
                  );
                },
                child: Container(
                  key: ValueKey(galleryIndex),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surface.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    '${galleryIndex + 1} / ${gallery.length}',
                    style: context.textTheme.labelMedium?.copyWith(
                      color: tokens.inkMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),

        // Swipe Hint (hidden on short heroes, where it would sit on top
        // of the counter pill)
        if (!shortHero)
          Positioned(
            bottom: AppSpacing.xl + 50,
            left: 0,
            right: 0,
            child: Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 1500),
                curve: Curves.easeInOut,
                builder: (context, value, child) {
                  return Opacity(
                    opacity: (math.sin(value * 2 * math.pi) * 0.5 + 0.5) * 0.6,
                    child: child,
                  );
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: tokens.inkMuted,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Swipe up for details',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.labelSmall?.copyWith(
                          color: tokens.inkMuted,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: tokens.inkMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ==================== PARALLAX FLOATING ELEMENTS ====================

class _ParallaxElements extends StatelessWidget {
  const _ParallaxElements({required this.tokens});
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Floating decorative circles
        Positioned(
          top: 60,
          right: 20,
          child: _FloatingCircle(
            size: 80,
            color: tokens.accent.withValues(alpha: 0.05),
            speed: 0.3,
            delay: 0,
          ),
        ),
        Positioned(
          top: 180,
          left: 10,
          child: _FloatingCircle(
            size: 120,
            color: tokens.badgeAlert.withValues(alpha: 0.04),
            speed: 0.5,
            delay: 0.3,
          ),
        ),
        Positioned(
          bottom: 100,
          right: 30,
          child: _FloatingCircle(
            size: 60,
            color: tokens.ratingStar.withValues(alpha: 0.05),
            speed: 0.4,
            delay: 0.6,
          ),
        ),
      ],
    );
  }
}

class _FloatingCircle extends StatefulWidget {
  const _FloatingCircle({
    required this.size,
    required this.color,
    required this.speed,
    required this.delay,
  });
  final double size;
  final Color color;
  final double speed;
  final double delay;

  @override
  State<_FloatingCircle> createState() => _FloatingCircleState();
}

class _FloatingCircleState extends State<_FloatingCircle>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: (8 / widget.speed).round()),
    )..repeat(reverse: true);
    Future.delayed(Duration(milliseconds: (widget.delay * 1000).round()), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final offset = math.sin(_controller.value * 2 * math.pi) * 15;
        return Transform.translate(
          offset: Offset(offset, offset * 0.5),
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.color,
              border: Border.all(
                color: widget.color.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
          ),
        );
      },
    );
  }
}

// ==================== PRODUCT DETAIL BOTTOM SHEET ====================

class _ProductDetailBottomSheet extends StatelessWidget {
  const _ProductDetailBottomSheet({
    required this.product,
    required this.activeSize,
    required this.expanded,
    required this.quantity,
    required this.isFav,
    required this.onSelectSize,
    required this.onToggleExpand,
    required this.onQuantityChanged,
    required this.onAddToCart,
    required this.onToggleFavorite,
    required this.tokens,
    required this.layout,
    required this.sizeSelectorController,
    required this.quantityController,
    required this.cartController,
  });

  final Product product;
  final String activeSize;
  final bool expanded;
  final int quantity;
  final bool isFav;
  final ValueChanged<String> onSelectSize;
  final VoidCallback onToggleExpand;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onAddToCart;
  final VoidCallback onToggleFavorite;
  final AppTokens tokens;
  final _DetailLayout layout;
  final AnimationController sizeSelectorController;
  final AnimationController quantityController;
  final AnimationController cartController;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusSheet),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 40,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag Handle with Animation
          _DragHandle(tokens: tokens),

          // Content. This lives inside the page's CustomScrollView, so it
          // must NOT nest its own scroll view: a Flexible +
          // SingleChildScrollView in unbounded (sliver) height traps the
          // gesture and clips on short screens. The outer sliver scrolls
          // the whole sheet instead. Padding and width cap adapt to the
          // viewport (full-bleed surface, centered capped column).
          Padding(
            padding: EdgeInsets.fromLTRB(
              layout.pagePadding,
              AppSpacing.md,
              layout.pagePadding,
              AppSpacing.xl,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: layout.contentMaxWidth),
                child: _ProductDetailBody(
                  product: product,
                  activeSize: activeSize,
                  expanded: expanded,
                  quantity: quantity,
                  onSelectSize: onSelectSize,
                  onToggleExpand: onToggleExpand,
                  onQuantityChanged: onQuantityChanged,
                  tokens: tokens,
                  sizeSelectorController: sizeSelectorController,
                  quantityController: quantityController,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== DRAG HANDLE ====================

class _DragHandle extends StatelessWidget {
  const _DragHandle({required this.tokens});
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.xs),
      width: 48,
      height: 4,
      decoration: BoxDecoration(
        color: tokens.border,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

// ==================== PRODUCT DETAIL BODY ====================

class _ProductDetailBody extends StatelessWidget {
  const _ProductDetailBody({
    required this.product,
    required this.activeSize,
    required this.expanded,
    required this.quantity,
    required this.onSelectSize,
    required this.onToggleExpand,
    required this.onQuantityChanged,
    required this.tokens,
    required this.sizeSelectorController,
    required this.quantityController,
  });

  final Product product;
  final String activeSize;
  final bool expanded;
  final int quantity;
  final ValueChanged<String> onSelectSize;
  final VoidCallback onToggleExpand;
  final ValueChanged<int> onQuantityChanged;
  final AppTokens tokens;
  final AnimationController sizeSelectorController;
  final AnimationController quantityController;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Badge & Rating Row
        _StaggeredEntrance(
          index: 0,
          child: _BadgeAndRating(product: product, tokens: tokens),
        ),
        const SizedBox(height: AppSpacing.md),

        // Name & Price
        _StaggeredEntrance(
          index: 1,
          child: _NameAndPrice(product: product, tokens: tokens),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Divider
        _StaggeredEntrance(
          index: 2,
          child: Divider(color: tokens.border, height: 1),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Size Selector
        _StaggeredEntrance(
          index: 3,
          child: _SizeSelector(
            sizes: product.availableSizes,
            activeSize: activeSize,
            onSelectSize: onSelectSize,
            tokens: tokens,
            controller: sizeSelectorController,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Quantity Selector
        _StaggeredEntrance(
          index: 4,
          child: _QuantitySelector(
            quantity: quantity,
            onChanged: onQuantityChanged,
            tokens: tokens,
            controller: quantityController,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Divider
        _StaggeredEntrance(
          index: 5,
          child: Divider(color: tokens.border, height: 1),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Description
        _StaggeredEntrance(
          index: 6,
          child: _ExpandableDescription(
            description:
                '${product.description} Studio lead time is ${product.leadTimeDays} days including pre-shrunk wash, precision placement, and final steam press.',
            expanded: expanded,
            onToggle: onToggleExpand,
            tokens: tokens,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // Details & Care Accordion
        _StaggeredEntrance(
          index: 7,
          child: _DetailsAccordion(product: product, tokens: tokens),
        ),
        const SizedBox(height: AppSpacing.xl),

        // Shipping & Returns
        _StaggeredEntrance(index: 8, child: _ShippingReturns(tokens: tokens)),
      ],
    );
  }
}

// ==================== STAGGERED ENTRANCE ====================

class _StaggeredEntrance extends StatelessWidget {
  const _StaggeredEntrance({required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 400 + index * 60),
      curve: AppMotion.easeOutQuart,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 25 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: child,
    );
  }
}

// ==================== BADGE AND RATING ====================

class _BadgeAndRating extends StatelessWidget {
  const _BadgeAndRating({required this.product, required this.tokens});
  final Product product;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    // Wrap (not Row): on narrow screens or at large text scales the
    // rating moves to its own line instead of overflowing the row.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (product.badge != null)
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 600),
            curve: Curves.elasticOut,
            builder: (context, value, child) {
              return Transform.scale(scale: value, child: child);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    tokens.badgeAlert.withValues(alpha: 0.15),
                    tokens.badgeAlert.withValues(alpha: 0.08),
                  ],
                ),
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                border: Border.all(
                  color: tokens.badgeAlert.withValues(alpha: 0.3),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: tokens.badgeAlert.withValues(alpha: 0.2),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    size: 12,
                    color: tokens.badgeAlert,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      product.badge!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.labelMedium?.copyWith(
                        color: tokens.badgeAlert,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          const SizedBox.shrink(),
        if (product.reviewCount > 0)
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width - AppSpacing.xl,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.star_rounded, size: 16, color: tokens.ratingStar),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    '${product.rating.toStringAsFixed(1)} (${product.reviewCount} reviews)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.labelMedium?.copyWith(
                      color: tokens.ink,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ==================== NAME AND PRICE ====================

class _NameAndPrice extends StatelessWidget {
  const _NameAndPrice({required this.product, required this.tokens});
  final Product product;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 360;
    final nameStyle =
        (compact
                ? context.textTheme.titleLarge
                : context.textTheme.headlineMedium)
            ?.copyWith(height: 1.1, letterSpacing: -0.5);
    final priceStyle =
        (compact
                ? context.textTheme.titleLarge
                : context.textTheme.headlineMedium)
            ?.copyWith(
              color: tokens.accent,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            );

    final nameBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          product.category.toUpperCase(),
          style: context.textTheme.labelSmall?.copyWith(
            color: tokens.inkMuted,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(product.name, style: nameStyle),
      ],
    );

    Widget priceBlock(CrossAxisAlignment alignment) {
      return Column(
        crossAxisAlignment: alignment,
        children: [
          if (product.compareAtPrice != null)
            Text(
              AppFormatters.currency(product.compareAtPrice!),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.labelMedium?.copyWith(
                decoration: TextDecoration.lineThrough,
                color: tokens.inkSubtle,
                decorationColor: tokens.inkSubtle,
              ),
            ),
          Text(
            AppFormatters.currency(product.basePrice),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: priceStyle,
          ),
          if (product.compareAtPrice != null)
            Container(
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: tokens.badgeAlert.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              ),
              child: Text(
                '${((1 - product.basePrice / product.compareAtPrice!) * 100).round()}% OFF',
                style: context.textTheme.labelSmall?.copyWith(
                  color: tokens.badgeAlert,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // Very narrow widths and large accessibility text scales: stack
        // the price under the name instead of squeezing both into one row.
        final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final stack = constraints.maxWidth < 300 || textScale >= 1.75;
        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              nameBlock,
              const SizedBox(height: AppSpacing.sm),
              priceBlock(CrossAxisAlignment.start),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: nameBlock),
            const SizedBox(width: AppSpacing.sm),
            // Cap the price column so a long currency string (or a large
            // text scale) can never starve/overflow the name column.
            Flexible(
              fit: FlexFit.loose,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * 0.45,
                ),
                child: priceBlock(CrossAxisAlignment.end),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ==================== SIZE SELECTOR ====================

class _SizeSelector extends StatelessWidget {
  const _SizeSelector({
    required this.sizes,
    required this.activeSize,
    required this.onSelectSize,
    required this.tokens,
    required this.controller,
  });

  final List<String> sizes;
  final String activeSize;
  final ValueChanged<String> onSelectSize;
  final AppTokens tokens;
  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Wrap: the hint drops to its own line on narrow screens instead
        // of overflowing against the "Size" title.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xxs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Size', style: context.textTheme.titleMedium),
            Text(
              'Model wears ${sizes[sizes.length ~/ 2]} • True to size',
              style: context.textTheme.labelMedium?.copyWith(
                color: tokens.inkMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        AnimatedBuilder(
          animation: controller,
          builder: (context, child) {
            Widget chipFor(int index, String size) {
              return _AnimatedSizeChip(
                label: size,
                selected: size == activeSize,
                onTap: () => onSelectSize(size),
                tokens: tokens,
                controller: controller,
                index: index,
              );
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                final textScale =
                    MediaQuery.textScalerOf(context).scale(16) / 16;
                final minChipWidth = 52.0 * textScale.clamp(1.0, 2.0);
                const gap = AppSpacing.sm;
                final needed =
                    sizes.length * minChipWidth + (sizes.length - 1) * gap;
                if (needed <= constraints.maxWidth) {
                  // Fits on one line: keep the stretched row look.
                  return Row(
                    children: sizes.asMap().entries.map((entry) {
                      final index = entry.key;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: index < sizes.length - 1 ? gap : 0,
                          ),
                          child: chipFor(index, entry.value),
                        ),
                      );
                    }).toList(),
                  );
                }
                // Too many/large sizes for one line: wrap into rows of
                // near-equal chips instead of crushing labels to fit.
                final perRow = (constraints.maxWidth / (minChipWidth + gap))
                    .floor()
                    .clamp(2, 4);
                final chipWidth =
                    (constraints.maxWidth - gap * (perRow - 1)) / perRow;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: sizes.asMap().entries.map((entry) {
                    return SizedBox(
                      width: chipWidth,
                      child: chipFor(entry.key, entry.value),
                    );
                  }).toList(),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _AnimatedSizeChip extends StatefulWidget {
  const _AnimatedSizeChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.tokens,
    required this.controller,
    required this.index,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final AppTokens tokens;
  final AnimationController controller;
  final int index;

  @override
  State<_AnimatedSizeChip> createState() => _AnimatedSizeChipState();
}

class _AnimatedSizeChipState extends State<_AnimatedSizeChip>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressController;
  late Animation<double> _pressScale;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _pressScale = Tween<double>(
      begin: 1.0,
      end: 0.9,
    ).animate(CurvedAnimation(parent: _pressController, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return GestureDetector(
      onTapDown: (_) => _pressController.forward(),
      onTapUp: (_) => _pressController.reverse(),
      onTapCancel: () => _pressController.reverse(),
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([widget.controller, _pressController]),
        builder: (context, child) {
          final pressScale = _pressScale.value;
          return Transform.scale(
            scale: pressScale,
            child: AnimatedContainer(
              duration: AppMotion.fast,
              curve: AppMotion.easeOut,
              // minHeight (not fixed height) so large text scales grow
              // the chip instead of clipping the label.
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: widget.selected ? tokens.accent : tokens.surfaceSubtle,
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                border: Border.all(
                  color: widget.selected
                      ? Colors.transparent
                      : tokens.border.withValues(alpha: 0.5),
                  width: 1.5,
                ),
                boxShadow: widget.selected
                    ? [
                        BoxShadow(
                          color: tokens.accent.withValues(alpha: 0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                          spreadRadius: -2,
                        ),
                      ]
                    : null,
              ),
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.labelMedium?.copyWith(
                  color: widget.selected ? tokens.onAccent : tokens.ink,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ==================== QUANTITY SELECTOR ====================

class _QuantitySelector extends StatelessWidget {
  const _QuantitySelector({
    required this.quantity,
    required this.onChanged,
    required this.tokens,
    required this.controller,
    this.compact = false,
  });

  final int quantity;
  final ValueChanged<int> onChanged;
  final AppTokens tokens;
  final AnimationController controller;

  /// Sticky-bar mode: no "Quantity" label (the bar is already
  /// height-constrained) and a narrower count slot, so price + selector
  /// + CTA fit on narrow screens instead of overflowing.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final buttonSize = compact ? 44.0 : 48.0;
    final stepper = AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            color: tokens.surfaceSubtle,
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _QuantityButton(
                icon: Icons.remove_rounded,
                onTap: () => onChanged(-1),
                tokens: tokens,
                enabled: quantity > 1,
                size: buttonSize,
              ),
              AnimatedContainer(
                duration: AppMotion.fast,
                curve: AppMotion.easeOut,
                constraints: BoxConstraints(minWidth: compact ? 32 : 60),
                alignment: Alignment.center,
                child: Text(
                  '$quantity',
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.ink,
                  ),
                ),
              ),
              _QuantityButton(
                icon: Icons.add_rounded,
                onTap: () => onChanged(1),
                tokens: tokens,
                enabled: quantity < 99,
                size: buttonSize,
              ),
            ],
          ),
        );
      },
    );

    if (compact) return stepper;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quantity', style: context.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        stepper,
      ],
    );
  }
}

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({
    required this.icon,
    required this.onTap,
    required this.tokens,
    this.enabled = true,
    this.size = 48,
  });

  final IconData icon;
  final VoidCallback onTap;
  final AppTokens tokens;
  final bool enabled;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 22,
            color: enabled ? tokens.ink : tokens.inkSubtle,
          ),
        ),
      ),
    );
  }
}

// ==================== EXPANDABLE DESCRIPTION ====================

class _ExpandableDescription extends StatelessWidget {
  const _ExpandableDescription({
    required this.description,
    required this.expanded,
    required this.onToggle,
    required this.tokens,
  });

  final String description;
  final bool expanded;
  final VoidCallback onToggle;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Description',
                style: context.textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (description.length > 180)
              GestureDetector(
                onTap: onToggle,
                child: AnimatedRotation(
                  duration: AppMotion.medium,
                  turns: expanded ? 0.5 : 0,
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: tokens.accent,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        AnimatedSize(
          duration: AppMotion.medium,
          curve: AppMotion.easeOut,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                description,
                style: context.textTheme.bodyMedium?.copyWith(
                  height: 1.6,
                  color: tokens.inkMuted,
                ),
                maxLines: expanded ? null : 3,
                overflow: expanded
                    ? TextOverflow.visible
                    : TextOverflow.ellipsis,
              ),
              if (description.length > 180) ...[
                const SizedBox(height: AppSpacing.xs),
                GestureDetector(
                  onTap: onToggle,
                  child: Text(
                    expanded ? 'Show Less' : 'Read More',
                    style: context.textTheme.labelLarge?.copyWith(
                      color: tokens.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ==================== DETAILS ACCORDION ====================

class _DetailsAccordion extends StatelessWidget {
  const _DetailsAccordion({required this.product, required this.tokens});

  final Product product;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    final details = [
      ('Material', 'Premium organic cotton blend • 320 GSM', Icons.eco_rounded),
      (
        'Fit',
        'Relaxed • Drop shoulder • Ribbed cuffs & hem',
        Icons.straighten_rounded,
      ),
      (
        'Care',
        'Machine wash cold • Tumble dry low • Iron inside out',
        Icons.local_laundry_service_rounded,
      ),
      (
        'Origin',
        'Designed in studio • Ethically manufactured',
        Icons.location_on_rounded,
      ),
      (
        'Lead Time',
        '${product.leadTimeDays} business days to craft',
        Icons.schedule_rounded,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Details & Care', style: context.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        ...details.asMap().entries.map((entry) {
          final index = entry.key;
          final detail = entry.value;
          return _StaggeredEntrance(
            index: 9 + index,
            child: _DetailRow(
              label: detail.$1,
              value: detail.$2,
              icon: detail.$3,
              tokens: tokens,
            ),
          );
        }),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    required this.icon,
    required this.tokens,
  });

  final String label;
  final String value;
  final IconData icon;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: tokens.border.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: tokens.accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(icon, size: 18, color: tokens.accent),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: context.textTheme.labelMedium?.copyWith(
                    color: tokens.inkMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: tokens.ink,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== SHIPPING & RETURNS ====================

class _ShippingReturns extends StatelessWidget {
  const _ShippingReturns({required this.tokens});
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.local_shipping_rounded, 'Free Shipping', 'On orders over \$100'),
      (
        Icons.assignment_return_rounded,
        'Easy Returns',
        '30-day hassle-free returns',
      ),
      (Icons.verified_rounded, 'Quality Guaranteed', 'Crafted to perfection'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Shipping & Returns', style: context.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        ...items.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          return _StaggeredEntrance(
            index: 15 + index,
            child: Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: tokens.surfaceSubtle,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(color: tokens.border.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: tokens.accent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                    child: Icon(item.$1, size: 20, color: tokens.accent),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.$2,
                          style: context.textTheme.labelLarge?.copyWith(
                            color: tokens.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          item.$3,
                          style: context.textTheme.labelSmall?.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

// ==================== STICKY ORDER BAR ====================

class _StickyOrderBar extends StatelessWidget {
  const _StickyOrderBar({
    required this.product,
    required this.selectedSize,
    required this.quantity,
    required this.onQuantityChanged,
    required this.onAddToCart,
    required this.tokens,
    required this.layout,
    required this.cartController,
    required this.quantityController,
  });

  final Product product;
  final String selectedSize;
  final int quantity;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onAddToCart;
  final AppTokens tokens;
  final _DetailLayout layout;
  final AnimationController cartController;
  final AnimationController quantityController;

  @override
  Widget build(BuildContext context) {
    // Compact stepper + tighter gaps/padding on narrow or short screens
    // so Total + quantity + CTA fit without overflowing the bar.
    final compact = layout.isCompactWidth || layout.isShortHeight;
    final gap = compact ? AppSpacing.sm : AppSpacing.md;
    final verticalPadding = layout.isShortHeight
        ? AppSpacing.sm
        : AppSpacing.md;
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(
          layout.pagePadding,
          verticalPadding,
          layout.pagePadding,
          verticalPadding,
        ),
        decoration: BoxDecoration(
          color: tokens.surface,
          border: Border(top: BorderSide(color: tokens.border)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 24,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: layout.contentMaxWidth),
            child: (layout.isCompactWidth || layout.textScale >= 1.5)
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Total',
                                  style: context.textTheme.labelMedium
                                      ?.copyWith(color: tokens.inkMuted),
                                ),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    AppFormatters.currency(
                                      product.basePrice * quantity,
                                    ),
                                    maxLines: 1,
                                    style: context.textTheme.titleLarge
                                        ?.copyWith(
                                          color: tokens.accent,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          _QuantitySelector(
                            quantity: quantity,
                            onChanged: onQuantityChanged,
                            tokens: tokens,
                            controller: quantityController,
                            compact: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _AnimatedAddToCartButton(
                        label: 'Add to Bag',
                        onPressed: onAddToCart,
                        tokens: tokens,
                        controller: cartController,
                        minHeight: 48,
                      ),
                    ],
                  )
                : Row(
                    children: [
                      // Price
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Total',
                              style: context.textTheme.labelMedium?.copyWith(
                                color: tokens.inkMuted,
                              ),
                            ),
                            Text(
                              AppFormatters.currency(
                                product.basePrice * quantity,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  (compact
                                          ? context.textTheme.titleLarge
                                          : context.textTheme.headlineMedium)
                                      ?.copyWith(
                                        color: tokens.accent,
                                        fontWeight: FontWeight.w700,
                                      ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: gap),
                      // Quantity (compact stepper: no label, narrower slot)
                      _QuantitySelector(
                        quantity: quantity,
                        onChanged: onQuantityChanged,
                        tokens: tokens,
                        controller: quantityController,
                        compact: true,
                      ),
                      SizedBox(width: gap),
                      // Add to Cart
                      Expanded(
                        flex: 2,
                        child: _AnimatedAddToCartButton(
                          label: 'Add to Bag',
                          onPressed: onAddToCart,
                          tokens: tokens,
                          controller: cartController,
                          minHeight: layout.isShortHeight ? 48 : 56,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

// ==================== ANIMATED ADD TO CART BUTTON ====================

class _AnimatedAddToCartButton extends StatefulWidget {
  const _AnimatedAddToCartButton({
    required this.label,
    required this.onPressed,
    required this.tokens,
    required this.controller,
    this.minHeight = 56,
  });

  final String label;
  final VoidCallback onPressed;
  final AppTokens tokens;
  final AnimationController controller;
  final double minHeight;

  @override
  State<_AnimatedAddToCartButton> createState() =>
      _AnimatedAddToCartButtonState();
}

class _AnimatedAddToCartButtonState extends State<_AnimatedAddToCartButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressController;
  late Animation<double> _pressScale;
  bool _loading = false;
  bool _success = false;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _pressScale = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _pressController, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    _pressController.forward();
    setState(() => _loading = true);
    widget.onPressed();
    await Future.delayed(const Duration(milliseconds: 600));
    if (mounted) {
      setState(() {
        _loading = false;
        _success = true;
      });
      await Future.delayed(const Duration(milliseconds: 800));
      if (mounted) {
        setState(() => _success = false);
      }
      _pressController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_pressController, widget.controller]),
      builder: (context, child) {
        final pressScale = _pressScale.value;
        final cartScale = 1.0 + widget.controller.value * 0.05;

        return Transform.scale(
          scale: pressScale * cartScale,
          child: Material(
            color: _success ? Colors.green : widget.tokens.accent,
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            child: InkWell(
              onTap: _loading || _success ? null : _handleTap,
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              child: Container(
                // minHeight + vertical padding: at large text scales the
                // label grows the button instead of clipping.
                constraints: BoxConstraints(minHeight: widget.minHeight),
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                alignment: Alignment.center,
                child: AnimatedSwitcher(
                  duration: AppMotion.medium,
                  transitionBuilder: (child, animation) {
                    return ScaleTransition(
                      scale: animation,
                      child: FadeTransition(opacity: animation, child: child),
                    );
                  },
                  child: _loading
                      ? SizedBox(
                          key: const ValueKey('loading'),
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: widget.tokens.onAccent,
                          ),
                        )
                      : _success
                      ? Row(
                          key: const ValueKey('success'),
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.check_rounded,
                              size: 22,
                              color: widget.tokens.onAccent,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Added!',
                              style: context.textTheme.labelLarge?.copyWith(
                                color: widget.tokens.onAccent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          key: const ValueKey('label'),
                          mainAxisSize: MainAxisSize.max,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.shopping_bag_outlined,
                              size: 22,
                              color: widget.tokens.onAccent,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                widget.label,
                                style: context.textTheme.labelLarge?.copyWith(
                                  color: widget.tokens.onAccent,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ==================== PARTICLE BURST ====================

class _ParticleBurst extends StatelessWidget {
  const _ParticleBurst({required this.controller, required this.color});

  final AnimationController controller;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (controller.value >= 1.0 || controller.value == 0.0) {
      return const SizedBox.shrink();
    }

    final screenWidth = MediaQuery.sizeOf(context).width;
    // Keep the burst inside narrow/short viewports.
    final maxDistance = math.min(80.0, screenWidth * 0.22);
    return Stack(
      children: List.generate(12, (index) {
        final angle = (index / 12) * 2 * math.pi;
        final delay = index * 0.02;
        final progress =
            (controller.value - delay).clamp(0.0, 1.0) / (1.0 - delay);

        if (progress <= 0) return const SizedBox.shrink();

        final distance = maxDistance * progress;
        final opacity = (1.0 - progress) * 0.8;
        final scale = (1.0 - progress) * 0.5;

        return Positioned(
          left: screenWidth / 2 + math.cos(angle) * distance - 6,
          bottom: 100 + math.sin(angle) * distance - 6,
          child: Opacity(
            opacity: opacity,
            child: Transform.scale(
              scale: scale,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.5),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

// ==================== RELATED PRODUCTS SECTION ====================

class _RelatedProductsSection extends ConsumerWidget {
  const _RelatedProductsSection({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final catalogAsync = ref.watch(catalogProductsProvider);

    return catalogAsync.when(
      data: (products) {
        final related = products
            .where(
              (p) =>
                  p.id != product.id &&
                  p.category == product.category &&
                  p.isActive,
            )
            .take(4)
            .toList();

        if (related.isEmpty) return const SizedBox.shrink();

        final layout = _DetailLayout.of(context);
        return Container(
          color: tokens.surface,
          padding: EdgeInsets.symmetric(
            horizontal: layout.pagePadding,
            vertical: AppSpacing.xl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: layout.contentMaxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'You may also like',
                          style: context.textTheme.titleLarge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.go(AppRoutes.buyerCatalog),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'View all',
                            style: context.textTheme.labelLarge,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // Card size derives from the available width and the
                  // text scale instead of fixed 180x220 / height 280:
                  // fixed sizes clipped the name/price at large text
                  // scales and looked lost on tablets.
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cardWidth = (constraints.maxWidth * 0.52)
                          .clamp(140.0, 220.0)
                          .toDouble();
                      final imageHeight = cardWidth * 220 / 180;
                      final textBlock = (54 * layout.textScale)
                          .clamp(54.0, 110.0)
                          .toDouble();
                      return SizedBox(
                        height: imageHeight + AppSpacing.sm + textBlock,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: EdgeInsets.only(right: layout.pagePadding),
                          itemCount: related.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(width: AppSpacing.md),
                          itemBuilder: (context, index) {
                            return _RelatedProductCard(
                              product: related[index],
                              index: index,
                              width: cardWidth,
                              imageHeight: imageHeight,
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}

class _RelatedProductCard extends StatelessWidget {
  const _RelatedProductCard({
    required this.product,
    required this.index,
    required this.width,
    required this.imageHeight,
  });

  final Product product;
  final int index;
  final double width;
  final double imageHeight;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 500 + index * 80),
      curve: AppMotion.easeOutQuart,
      builder: (_, value, child) {
        return Transform.translate(
          offset: Offset(30 * (1 - value), 0),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: SizedBox(
        width: width,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => context.push('/buyer/catalog/${product.id}'),
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Hero(
                  tag: 'product-${product.id}',
                  child: DemoImage(
                    silhouette: product.silhouette,
                    imageAsset: product.imageAsset,
                    width: width,
                    height: imageHeight,
                    backgroundColor: tokens.surfaceSubtle,
                    radius: AppSpacing.radiusLg,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  product.name,
                  style: context.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  AppFormatters.currency(product.basePrice),
                  maxLines: 1,
                  style: context.textTheme.titleMedium?.copyWith(
                    color: tokens.accent,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==================== SKELETON ====================

class _ProductDetailSkeleton extends StatelessWidget {
  const _ProductDetailSkeleton({required this.heroHeight});
  final double heroHeight;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: heroHeight,
          pinned: true,
          backgroundColor: tokens.detailBackdrop,
          elevation: 0,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(color: tokens.surfaceSubtle),
          ),
        ),
        SliverToBoxAdapter(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppSpacing.radiusSheet),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 100, height: 16),
                  const SizedBox(height: AppSpacing.xs),
                  SkeletonBox(width: double.infinity, height: 32),
                  const SizedBox(height: AppSpacing.xs),
                  SkeletonBox(width: 100, height: 24),
                  const SizedBox(height: AppSpacing.lg),
                  SkeletonBox(width: double.infinity, height: 48),
                  const SizedBox(height: AppSpacing.lg),
                  SkeletonBox(width: double.infinity, height: 20),
                  const SizedBox(height: AppSpacing.xs),
                  SkeletonBox(width: double.infinity, height: 20),
                  const SizedBox(height: AppSpacing.xs),
                  SkeletonBox(width: 200, height: 20),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
