import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/admin/dashboard/application/admin_dashboard_controller.dart';
import 'package:vastra_bysila/admin/orders/application/admin_orders_controller.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/theme/app_responsive.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/utils/formatters.dart';
import 'package:vastra_bysila/core/widgets/app_button.dart';
import 'package:vastra_bysila/core/widgets/app_text_field.dart';
import 'package:vastra_bysila/core/widgets/demo_image.dart';
import 'package:vastra_bysila/core/widgets/empty_state.dart';
import 'package:vastra_bysila/core/widgets/icon_square_button.dart';
import 'package:vastra_bysila/core/widgets/skeleton_loader.dart';
import 'package:vastra_bysila/core/widgets/status_chip.dart';
import 'package:vastra_bysila/shared/models/order.dart';
import 'package:vastra_bysila/shared/models/order_status.dart';
import 'package:vastra_bysila/shared/providers/repository_providers.dart';
import 'package:vastra_bysila/shared/utils/pricing.dart';

/// Lets studio admins review an order and update its price and fulfilment details.
class AdminOrderDetailPage extends ConsumerStatefulWidget {
  const AdminOrderDetailPage({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<AdminOrderDetailPage> createState() =>
      _AdminOrderDetailPageState();
}

class _AdminOrderDetailPageState extends ConsumerState<AdminOrderDetailPage> {
  final _costController = TextEditingController();
  final _profitController = TextEditingController();
  OrderStatus? _status;
  DateTime? _deliveryDate;
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _costController.dispose();
    _profitController.dispose();
    super.dispose();
  }

  void _initFromOrder(CustomOrder order) {
    // Avoid replacing edits when Riverpod rebuilds the page.
    if (_initialized) return;
    _costController.text = order.cost.toStringAsFixed(0);
    _profitController.text = order.profitPercent.toStringAsFixed(0);
    _status = order.status;
    _deliveryDate = order.deliveryDate;
    _initialized = true;
  }

  Future<void> _pickDate(BuildContext context) async {
    final initial = _deliveryDate ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() => _deliveryDate = picked);
    }
  }

  Future<void> _save(CustomOrder order) async {
    final cost = double.tryParse(_costController.text.trim());
    final profit = double.tryParse(_profitController.text.trim());
    // Keep out-of-range values from being written as the order's final pricing.
    if (cost == null ||
        profit == null ||
        cost < 0 ||
        cost > 10000000 ||
        profit < 0 ||
        profit > 1000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid cost and profit values.')),
      );
      return;
    }
    setState(() => _saving = true);

    final updated = order.copyWith(
      cost: cost,
      profitPercent: profit,
      status: _status ?? order.status,
      deliveryDate: _deliveryDate ?? order.deliveryDate,
    );

    try {
      await ref.read(orderRepositoryProvider).updateOrder(updated);
      ref.invalidate(adminAllOrdersProvider);
      ref.invalidate(adminOrderDetailProvider(widget.orderId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order ${order.id} updated'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.pop();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not update order: $error'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderAsync = ref.watch(adminOrderDetailProvider(widget.orderId));
    final tokens = context.tokens;
    final responsive = AppResponsive.of(context);
    final animationsEnabled =
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 980,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  responsive.horizontalPadding,
                  AppSpacing.sm,
                  responsive.horizontalPadding,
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
                        'Order ${widget.orderId}',
                        style: context.textTheme.titleLarge,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.minTouchTarget),
                  ],
                ),
              ),
              Expanded(
                child: orderAsync.when(
                  loading: () => Padding(
                    padding: EdgeInsets.all(responsive.horizontalPadding),
                    child: const SkeletonList(itemCount: 3),
                  ),
                  error: (err, _) => EmptyState(
                    icon: Icons.error_outline,
                    title: 'Could not load order',
                    message: err.toString(),
                    actionLabel: 'Retry',
                    onAction: () => ref.invalidate(
                      adminOrderDetailProvider(widget.orderId),
                    ),
                  ),
                  data: (order) {
                    if (order == null) {
                      return const EmptyState(
                        icon: Icons.inbox_outlined,
                        title: 'Order not found',
                        message: 'This order may have been removed.',
                      );
                    }

                    _initFromOrder(order);
                    final cost =
                        double.tryParse(_costController.text.trim()) ?? 0;
                    final pct =
                        double.tryParse(_profitController.text.trim()) ?? 0;
                    final pricing = calculateOrderPricing(
                      cost: cost,
                      profitPercent: pct,
                    );
                    final currentStatus = _status ?? order.status;

                    final overviewCard = _OrderOverviewCard(
                      order: order,
                      currentStatus: currentStatus,
                    );

                    final controlsCard = _OrderControlsCard(
                      order: order,
                      costController: _costController,
                      profitController: _profitController,
                      pricing: pricing,
                      selectedStatus: currentStatus,
                      deliveryDate: _deliveryDate ?? order.deliveryDate,
                      saving: _saving,
                      onFieldChanged: () => setState(() {}),
                      onSelectStatus: (s) => setState(() => _status = s),
                      onPickDate: () => _pickDate(context),
                      onSave: () => _save(order),
                    );

                    Widget body;
                    if (responsive.width >= 820 && !responsive.isLargeText) {
                      body = SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.all(responsive.horizontalPadding),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 5, child: overviewCard),
                            const SizedBox(width: AppSpacing.lg),
                            Expanded(flex: 6, child: controlsCard),
                          ],
                        ),
                      );
                    } else {
                      body = ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.all(responsive.horizontalPadding),
                        children: [
                          overviewCard,
                          const SizedBox(height: AppSpacing.md),
                          controlsCard,
                        ],
                      );
                    }

                    body = RefreshIndicator(
                      onRefresh: () async {
                        ref.invalidate(
                          adminOrderDetailProvider(widget.orderId),
                        );
                        await ref.read(
                          adminOrderDetailProvider(widget.orderId).future,
                        );
                      },
                      child: body,
                    );

                    if (!animationsEnabled) return body;
                    return body
                        .animate()
                        .fadeIn(
                          duration: AppMotion.medium,
                          curve: AppMotion.easeOut,
                        )
                        .slideY(
                          begin: 0.04,
                          duration: AppMotion.medium,
                          curve: AppMotion.easeOutQuart,
                        );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderOverviewCard extends StatelessWidget {
  const _OrderOverviewCard({required this.order, required this.currentStatus});

  final CustomOrder order;
  final OrderStatus currentStatus;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Hero(
                tag: 'admin-order-${order.id}',
                child: DemoImage(
                  silhouette: order.silhouette,
                  imageAsset: order.imageAsset,
                  size: 76,
                  radius: AppSpacing.radiusMd,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusChip(
                      status: currentStatus,
                      isOverdue: order.isOverdue,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      order.customerName,
                      style: context.textTheme.titleLarge,
                    ),
                    Text(
                      order.customerHandle,
                      style: context.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              _MetaChip(
                icon: Icons.checkroom_outlined,
                label: order.productName,
              ),
              _MetaChip(
                icon: Icons.straighten_rounded,
                label: 'Size ${order.size}',
              ),
              _MetaChip(
                icon: Icons.layers_outlined,
                label: 'Qty ${order.quantity}',
              ),
              _MetaChip(
                icon: order.source == OrderSource.instagram
                    ? Icons.camera_alt_outlined
                    : Icons.smartphone_outlined,
                label: order.source == OrderSource.instagram
                    ? 'Instagram'
                    : 'App',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: tokens.surfaceSubtle,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Delivery address',
                  style: context.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.ink,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                if (order.deliveryAddress case final address?) ...[
                  Text(address.recipientName),
                  Text(address.phone),
                  Text(
                    [
                      address.addressLine1,
                      if (address.addressLine2.isNotEmpty)
                        address.addressLine2,
                      '${address.city}, ${address.state} ${address.postalCode}',
                      address.country,
                    ].join('\n'),
                  ),
                ] else
                  Text(
                    'No delivery address provided.',
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: tokens.surfaceSubtle,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Studio Notes',
                  style: context.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.ink,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(order.notes, style: context.textTheme.bodyLarge),
                if (order.referenceImagePath != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    order.referenceImageLabel ?? 'Reference artwork',
                    style: context.textTheme.labelLarge,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  DemoImage(
                    silhouette: order.silhouette,
                    imageAsset: order.referenceImagePath,
                    width: double.infinity,
                    height: 220,
                    radius: AppSpacing.radiusMd,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs + 2,
      ),
      decoration: BoxDecoration(
        color: tokens.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: tokens.inkMuted),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: context.textTheme.labelMedium?.copyWith(
                color: tokens.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderControlsCard extends StatelessWidget {
  const _OrderControlsCard({
    required this.order,
    required this.costController,
    required this.profitController,
    required this.pricing,
    required this.selectedStatus,
    required this.deliveryDate,
    required this.saving,
    required this.onFieldChanged,
    required this.onSelectStatus,
    required this.onPickDate,
    required this.onSave,
  });

  final CustomOrder order;
  final TextEditingController costController;
  final TextEditingController profitController;
  final PriceBreakdown pricing;
  final OrderStatus selectedStatus;
  final DateTime deliveryDate;
  final bool saving;
  final VoidCallback onFieldChanged;
  final ValueChanged<OrderStatus> onSelectStatus;
  final VoidCallback onPickDate;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final responsive = AppResponsive.of(context);
    final stackFields = responsive.isExtraNarrow || responsive.isLargeText;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pricing & Margin', style: context.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          if (stackFields) ...[
            AppTextField(
              label: 'Cost',
              controller: costController,
              keyboardType: TextInputType.number,
              onChanged: (_) => onFieldChanged(),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppTextField(
              label: 'Profit %',
              controller: profitController,
              keyboardType: TextInputType.number,
              onChanged: (_) => onFieldChanged(),
            ),
          ] else
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: 'Cost',
                    controller: costController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => onFieldChanged(),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppTextField(
                    label: 'Profit %',
                    controller: profitController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => onFieldChanged(),
                  ),
                ),
              ],
            ),
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  tokens.bannerWarm,
                  tokens.bannerWarm.withValues(alpha: 0.65),
                ],
              ),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.sm,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Selling price', style: context.textTheme.labelMedium),
                    Text(
                      AppFormatters.currency(pricing.sellingPrice),
                      style: context.textTheme.titleLarge,
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Net profit', style: context.textTheme.labelMedium),
                    Text(
                      AppFormatters.currency(pricing.profit),
                      style: context.textTheme.titleLarge,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Production Stage', style: context.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: OrderStatus.values.map((s) {
              final selected = s == selectedStatus;
              return InkWell(
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                onTap: () => onSelectStatus(s),
                child: AnimatedContainer(
                  duration: AppMotion.resolve(context, AppMotion.fast),
                  curve: AppMotion.easeOut,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs + 2,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? tokens.accent : tokens.surfaceSubtle,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  child: Text(
                    s.label,
                    style: context.textTheme.labelMedium?.copyWith(
                      color: selected ? tokens.onAccent : tokens.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'Delivery: ${AppFormatters.shortDate(deliveryDate)}',
            variant: AppButtonVariant.secondary,
            icon: Icons.calendar_today_outlined,
            onPressed: onPickDate,
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'Save Changes',
            icon: Icons.check_rounded,
            isLoading: saving,
            onPressed: onSave,
          ),
        ],
      ),
    );
  }
}
