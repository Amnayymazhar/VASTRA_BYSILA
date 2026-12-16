import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/auth/application/auth_controller.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_responsive.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/utils/formatters.dart';
import 'package:vastra_bysila/core/widgets/app_button.dart';
import 'package:vastra_bysila/core/widgets/demo_image.dart';
import 'package:vastra_bysila/core/widgets/empty_state.dart';
import 'package:vastra_bysila/public/cart/application/cart_controller.dart';
import 'package:vastra_bysila/public/cart/presentation/delivery_address_dialog.dart';
import 'package:vastra_bysila/public/orders/application/buyer_orders_controller.dart';
import 'package:vastra_bysila/shared/models/delivery_address.dart';
import 'package:vastra_bysila/shared/models/order.dart';
import 'package:vastra_bysila/shared/models/order_status.dart';
import 'package:vastra_bysila/shared/models/product.dart';
import 'package:vastra_bysila/shared/providers/repository_providers.dart';

/// Displays the buyer's bag and submits its items as a custom order request.
class CartPage extends ConsumerStatefulWidget {
  const CartPage({super.key, this.autoCheckout = false});

  final bool autoCheckout;

  @override
  ConsumerState<CartPage> createState() => _CartPageState();
}

class _CartPageState extends ConsumerState<CartPage> {
  bool _checkingOut = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoCheckout) _scheduleAutoCheckout();
  }

  @override
  void didUpdateWidget(covariant CartPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.autoCheckout && !oldWidget.autoCheckout) {
      _scheduleAutoCheckout();
    }
  }

  void _scheduleAutoCheckout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _checkout(ref.read(cartProvider));
    });
  }

  Future<void> _checkout(List<CartItem> items) async {
    if (items.isEmpty || _checkingOut) return;

    final user = ref.read(authControllerProvider).valueOrNull;
    if (user == null) {
      const returnTo = '${AppRoutes.buyerBag}?checkout=1';
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Sign in to continue'),
          content: const Text(
            'Create an account or sign in to submit your order request. '
            'Your bag will be ready when you return.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Not now'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.go(
                  '${AppRoutes.signup}?returnTo=${Uri.encodeComponent(returnTo)}',
                );
              },
              child: const Text('Create account'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.go(
                  '${AppRoutes.login}?returnTo=${Uri.encodeComponent(returnTo)}',
                );
              },
              child: const Text('Sign in'),
            ),
          ],
        ),
      );
      return;
    }

    setState(() => _checkingOut = true);

    try {
      final products = await Future.wait(
        items.map(
          (item) => ref
              .read(productRepositoryProvider)
              .getProductById(item.product.id),
        ),
      );
      final latestById = <String, Product>{};
      for (var index = 0; index < items.length; index++) {
        final latest = products[index];
        if (latest != null) latestById[latest.id] = latest;
      }

      CartItem? unavailableItem;
      for (final item in items) {
        final latest = latestById[item.product.id];
        if (latest == null ||
            !latest.isActive ||
            !latest.availableSizes.contains(item.size)) {
          unavailableItem = item;
          break;
        }
      }
      if (unavailableItem != null) {
        ref.read(cartProvider.notifier).replaceProducts(latestById);
        throw StateError(
          '${unavailableItem.product.name} is no longer available in size ${unavailableItem.size}. Remove it or choose another size.',
        );
      }

      final changed = items.any((item) {
        final latest = latestById[item.product.id];
        return latest == null ||
            latest.name != item.product.name ||
            latest.basePrice != item.product.basePrice ||
            latest.silhouette != item.product.silhouette ||
            latest.leadTimeDays != item.product.leadTimeDays ||
            latest.imageAsset != item.product.imageAsset ||
            !listEquals(latest.availableSizes, item.product.availableSizes) ||
            !listEquals(latest.galleryAssets, item.product.galleryAssets);
      });
      if (changed) {
        ref.read(cartProvider.notifier).replaceProducts(latestById);
        throw StateError(
          'Catalog details changed. Review the updated bag and submit again.',
        );
      }

      final address = await showDialog<DeliveryAddress>(
        context: context,
        builder: (context) => DeliveryAddressDialog(
          initialAddress: user.savedDeliveryAddress,
          name: user.name,
          phone: user.phone,
        ),
      );
      if (address == null) return;

      await ref
          .read(authControllerProvider.notifier)
          .saveDeliveryAddress(address);

      final now = DateTime.now();
      final orders = items.map((item) {
        final product = latestById[item.product.id]!;
        final total = product.basePrice * item.quantity;
        return CustomOrder(
          id: '',
          customerId: user.id,
          customerName: user.name,
          customerHandle: user.email,
          source: OrderSource.app,
          productId: product.id,
          productName: product.name,
          silhouette: product.silhouette,
          imageAsset: product.imageAsset,
          size: item.size,
          quantity: item.quantity,
          notes: '',
          status: OrderStatus.pending,
          createdAt: now,
          deliveryDate: now.add(Duration(days: product.leadTimeDays)),
          cost: total * 0.6,
          profitPercent: 66.67,
          deliveryAddress: address,
        );
      }).toList(growable: false);
      await ref.read(orderRepositoryProvider).createOrders(orders);
      ref.read(cartProvider.notifier).clear();
      ref.invalidate(buyerOrdersProvider);
      if (mounted) {
        context.go(AppRoutes.buyerOrders);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${orders.length} ${orders.length == 1 ? 'request' : 'requests'} sent. No payment was collected.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        final message = error is StateError
            ? error.message
            : 'Could not submit the request. Check your connection and try again. Your bag is unchanged.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message.toString()),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _checkingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(cartProvider);
    final tokens = context.tokens;
    final total = items.fold<double>(0, (sum, item) => sum + item.total);

    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        title: Text('Your Bag', style: context.textTheme.titleLarge),
        centerTitle: true,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: tokens.background,
      ),
      body: items.isEmpty
          ? EmptyState(
              icon: Icons.shopping_bag_outlined,
              title: 'Your bag is empty',
              message: 'Add a piece from the catalog and it will appear here.',
              actionLabel: 'Browse Catalog',
              onAction: () => context.go(AppRoutes.buyerCatalog),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: items.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return _CartItemTile(
                        item: item,
                        enabled: !_checkingOut,
                        onQuantityChanged: (quantity) => ref
                            .read(cartProvider.notifier)
                            .updateQuantity(
                              productId: item.product.id,
                              size: item.size,
                              quantity: quantity,
                            ),
                        onRemove: () => ref
                            .read(cartProvider.notifier)
                            .removeProduct(
                              productId: item.product.id,
                              size: item.size,
                            ),
                      );
                    },
                  ),
                ),
                _CheckoutFooter(
                  total: total,
                  isLoading: _checkingOut,
                  bottomClearance: AppResponsive.of(context).isTablet
                      ? 0
                      : AppSpacing.floatingNavClearance,
                  onCheckout: () => _checkout(items),
                ),
              ],
            ),
    );
  }
}

class _CartItemTile extends StatelessWidget {
  const _CartItemTile({
    required this.item,
    required this.enabled,
    required this.onQuantityChanged,
    required this.onRemove,
  });

  final CartItem item;
  final bool enabled;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        children: [
          DemoImage(
            silhouette: item.product.silhouette,
            imageAsset: item.product.imageAsset,
            size: 76,
            radius: AppSpacing.radiusMd,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Size ${item.size} · ${AppFormatters.currency(item.product.basePrice)}',
                  style: context.textTheme.bodySmall?.copyWith(
                    color: tokens.inkMuted,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    _QuantityButton(
                      icon: Icons.remove,
                      enabled: enabled && item.quantity > 1,
                      onPressed: () => onQuantityChanged(item.quantity - 1),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: Text('${item.quantity}'),
                    ),
                    _QuantityButton(
                      icon: Icons.add,
                      enabled: enabled && item.quantity < 99,
                      onPressed: () => onQuantityChanged(item.quantity + 1),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                tooltip: 'Remove from bag',
                onPressed: enabled ? onRemove : null,
                icon: const Icon(Icons.delete_outline_rounded),
                visualDensity: VisualDensity.compact,
              ),
              Text(
                AppFormatters.currency(item.total),
                style: context.textTheme.labelLarge,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({
    required this.icon,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return IconButton(
      tooltip: icon == Icons.add ? 'Increase quantity' : 'Decrease quantity',
      onPressed: enabled ? onPressed : null,
      icon: Icon(icon, size: 16),
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 32, height: 32),
      style: IconButton.styleFrom(
        backgroundColor: tokens.surfaceSubtle,
        foregroundColor: tokens.ink,
        padding: EdgeInsets.zero,
      ),
    );
  }
}

class _CheckoutFooter extends StatelessWidget {
  const _CheckoutFooter({
    required this.total,
    required this.isLoading,
    required this.bottomClearance,
    required this.onCheckout,
  });

  final double total;
  final bool isLoading;
  final double bottomClearance;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        bottomClearance,
      ),
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Estimated total', style: context.textTheme.titleMedium),
              Text(
                AppFormatters.currency(total),
                style: context.textTheme.titleLarge,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Submit order request',
            icon: Icons.send_outlined,
            isLoading: isLoading,
            onPressed: isLoading ? null : onCheckout,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'This is a request, not a payment. Final details are confirmed by the studio. Your bag is temporary and clears if you sign out or close the app.',
            style: context.textTheme.bodySmall?.copyWith(
              color: tokens.inkMuted,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
