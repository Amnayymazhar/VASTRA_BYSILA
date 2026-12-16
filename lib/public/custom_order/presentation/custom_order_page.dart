import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vastra_bysila/auth/application/auth_controller.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/utils/formatters.dart';
import 'package:vastra_bysila/core/widgets/app_button.dart';
import 'package:vastra_bysila/core/widgets/app_text_field.dart';
import 'package:vastra_bysila/core/widgets/demo_image.dart';
import 'package:vastra_bysila/core/widgets/empty_state.dart';
import 'package:vastra_bysila/core/widgets/icon_square_button.dart';
import 'package:vastra_bysila/core/widgets/skeleton_loader.dart';
import 'package:vastra_bysila/public/orders/application/buyer_orders_controller.dart';
import 'package:vastra_bysila/public/catalog/application/catalog_controller.dart';
import 'package:vastra_bysila/public/cart/presentation/delivery_address_dialog.dart';
import 'package:vastra_bysila/public/product_detail/presentation/product_detail_page.dart';
import 'package:vastra_bysila/shared/models/delivery_address.dart';
import 'package:vastra_bysila/shared/models/order.dart';
import 'package:vastra_bysila/shared/models/order_status.dart';
import 'package:vastra_bysila/shared/models/product.dart';
import 'package:vastra_bysila/shared/providers/repository_providers.dart';

/// Collects the size and notes needed to send a custom-order request.
class CustomOrderPage extends ConsumerStatefulWidget {
  const CustomOrderPage({super.key, required this.productId, this.initialSize});

  final String productId;
  final String? initialSize;

  @override
  ConsumerState<CustomOrderPage> createState() => _CustomOrderPageState();
}

class _CustomOrderPageState extends ConsumerState<CustomOrderPage> {
  final _notesController = TextEditingController();
  late String? _selectedSize = widget.initialSize;
  int _quantity = 1;
  Uint8List? _imageBytes;
  String? _imageLabel;
  String? _imageMimeType;
  String? _notesError;
  bool _submitting = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked != null && mounted) {
        final bytes = await picked.readAsBytes();
        if (!mounted) return;
        setState(() {
          _imageBytes = bytes;
          _imageLabel = picked.name;
          _imageMimeType = picked.mimeType;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not select that image: $error')),
        );
      }
    }
  }

  Future<void> _submit(Product product) async {
    final notes = _notesController.text.trim();
    final size = _selectedSize ?? product.availableSizes.first;
    if (!product.availableSizes.contains(size)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a currently available size.')),
      );
      return;
    }
    if (_quantity > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maximum quantity is 100 per request.')),
      );
      return;
    }
    if (notes.length < 6) {
      setState(() {
        _notesError = 'Tell us what to print, where, and in which size.';
      });
      return;
    }

    setState(() => _submitting = true);
    final user = ref.read(authControllerProvider).valueOrNull;
    if (user == null) {
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in before placing an order.')),
      );
      return;
    }

    final now = DateTime.now();
    String? referencePath;

    try {
      final currentProduct = await ref
          .read(productRepositoryProvider)
          .getProductById(product.id);
      if (currentProduct == null ||
          !currentProduct.isActive ||
          !currentProduct.availableSizes.contains(size)) {
        throw StateError(
          'This garment or size is no longer available. Return to the catalog and choose another.',
        );
      }
      if (currentProduct.name != product.name ||
          currentProduct.basePrice != product.basePrice ||
          currentProduct.silhouette != product.silhouette ||
          currentProduct.leadTimeDays != product.leadTimeDays ||
          currentProduct.imageAsset != product.imageAsset ||
          !listEquals(currentProduct.availableSizes, product.availableSizes)) {
        ref.invalidate(catalogProductsProvider);
        throw StateError(
          'Catalog details changed. Return to the catalog and review the updated estimate before submitting.',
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

      if (_imageBytes != null) {
        referencePath = await ref
            .read(storageRepositoryProvider)
            .uploadOrderReference(
              userId: user.id,
              bytes: _imageBytes!,
              fileName: _imageLabel ?? '',
              contentType: _imageMimeType,
            );
      }
      final order = CustomOrder(
        id: '',
        customerId: user.id,
        customerName: user.name,
        customerHandle: user.email,
        source: OrderSource.app,
        productId: product.id,
        productName: currentProduct.name,
        silhouette: currentProduct.silhouette,
        imageAsset: currentProduct.imageAsset,
        size: size,
        quantity: _quantity,
        notes: notes,
        status: OrderStatus.pending,
        createdAt: now,
        deliveryDate: now.add(Duration(days: currentProduct.leadTimeDays)),
        cost: currentProduct.basePrice * _quantity * 0.6,
        profitPercent: 66.67,
        referenceImagePath: referencePath,
        referenceImageLabel: _imageLabel,
        deliveryAddress: address,
      );

      final created = await ref
          .read(orderRepositoryProvider)
          .createOrder(order);
      ref.invalidate(buyerOrdersProvider);
      if (mounted) context.go('/buyer/order-success/${created.id}');
    } catch (error) {
      var message = error is StateError
          ? error.message.toString()
          : 'Could not submit the request. Check your connection and try again.';
      if (referencePath != null) {
        try {
          await ref
              .read(storageRepositoryProvider)
              .deleteOrderReference(
                userId: user.id,
                storagePath: referencePath,
              );
        } catch (cleanupError) {
          message =
              '$message\nCould not remove the uploaded image: $cleanupError';
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productDetailProvider(widget.productId));
    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        bottom: false,
        child: productAsync.when(
          loading: () => const SkeletonList(itemCount: 3),
          error: (err, _) => EmptyState(
            icon: Icons.error_outline,
            title: 'Could not load garment',
            message: err.toString(),
            actionLabel: 'Retry',
            onAction: () =>
                ref.invalidate(productDetailProvider(widget.productId)),
          ),
          data: (product) {
            if (product == null) {
              return const EmptyState(
                icon: Icons.checkroom_outlined,
                title: 'Garment not found',
                message: 'Please select another garment from the catalog.',
              );
            }

            final activeSize = _selectedSize ?? product.availableSizes.first;
            final liveTotal = product.basePrice * _quantity;

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.xs,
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
                          'Customize Piece',
                          style: context.textTheme.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.minTouchTarget),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(productDetailProvider(widget.productId));
                      await ref.read(
                        productDetailProvider(widget.productId).future,
                      );
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: tokens.surfaceSubtle,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusLg,
                            ),
                          ),
                          child: Row(
                            children: [
                              DemoImage(
                                silhouette: product.silhouette,
                                imageAsset: product.imageAsset,
                                size: 68,
                                radius: AppSpacing.radiusMd,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product.name,
                                      style: context.textTheme.titleMedium,
                                    ),
                                    Text(
                                      '${AppFormatters.currency(product.basePrice)} each · ${product.leadTimeDays}d lead',
                                      style: context.textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Reference artwork',
                          style: context.textTheme.labelLarge,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        AppButton(
                          label: _imageLabel ?? 'Upload reference image',
                          variant: AppButtonVariant.secondary,
                          icon: Icons.upload_file_outlined,
                          onPressed: _pickImage,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text('Size', style: context.textTheme.labelLarge),
                        const SizedBox(height: AppSpacing.xs),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: tokens.surfaceSubtle,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusPill,
                            ),
                          ),
                          child: Row(
                            children: product.availableSizes.map((s) {
                              final selected = s == activeSize;
                              return Expanded(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusPill,
                                  ),
                                  onTap: () =>
                                      setState(() => _selectedSize = s),
                                  child: AnimatedContainer(
                                    duration: AppMotion.resolve(
                                      context,
                                      AppMotion.fast,
                                    ),
                                    curve: AppMotion.easeOut,
                                    height: 40,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? tokens.accent
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.radiusPill,
                                      ),
                                    ),
                                    child: Text(
                                      s,
                                      style: context.textTheme.labelMedium
                                          ?.copyWith(
                                            color: selected
                                                ? tokens.onAccent
                                                : tokens.ink,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Quantity',
                              style: context.textTheme.labelLarge,
                            ),
                            Row(
                              children: [
                                IconSquareButton(
                                  icon: Icons.remove,
                                  tooltip: 'Decrease quantity',
                                  onPressed: () {
                                    if (_quantity > 1) {
                                      setState(() => _quantity--);
                                    }
                                  },
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                  ),
                                  child: Text(
                                    '$_quantity',
                                    style: context.textTheme.titleMedium,
                                  ),
                                ),
                                IconSquareButton(
                                  icon: Icons.add,
                                  tooltip: 'Increase quantity',
                                  onPressed: () {
                                    if (_quantity < 100) {
                                      setState(() => _quantity++);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          label: 'Print & tailoring notes',
                          controller: _notesController,
                          hint:
                              'Tell us what to print, where, and in which size',
                          maxLines: 3,
                          errorText: _notesError,
                          onChanged: (_) {
                            if (_notesError != null) {
                              setState(() => _notesError = null);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    border: Border(top: BorderSide(color: tokens.border)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Estimated request total',
                              style: context.textTheme.bodyMedium,
                            ),
                            Text(
                              AppFormatters.currency(liveTotal),
                              style: context.textTheme.titleLarge,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        AppButton(
                          label: 'Send Order Request',
                          isLoading: _submitting,
                          onPressed: () => _submit(product),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
