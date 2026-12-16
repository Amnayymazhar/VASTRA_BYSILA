import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/utils/formatters.dart';
import 'package:vastra_bysila/core/widgets/demo_image.dart';
import 'package:vastra_bysila/core/widgets/empty_state.dart';
import 'package:vastra_bysila/core/widgets/icon_square_button.dart';
import 'package:vastra_bysila/core/widgets/skeleton_loader.dart';
import 'package:vastra_bysila/core/widgets/status_chip.dart';
import 'package:vastra_bysila/public/orders/application/buyer_orders_controller.dart';
import 'package:vastra_bysila/shared/models/order_status.dart';

/// Shows one order's details and progress through the studio workflow.
class BuyerOrderDetailPage extends ConsumerWidget {
  const BuyerOrderDetailPage({super.key, required this.orderId});

  final String orderId;

  static const List<OrderStatus> _timelineSteps = [
    OrderStatus.pending,
    OrderStatus.inProgress,
    OrderStatus.qualityCheck,
    OrderStatus.delivered,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(buyerOrderDetailProvider(orderId));
    final tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: Column(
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
                      'Order $orderId',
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
                  ref.invalidate(buyerOrderDetailProvider(orderId));
                  await ref.read(buyerOrderDetailProvider(orderId).future);
                },
                child: orderAsync.when(
                  loading: () => ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: 3,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, _) => const SkeletonBox(height: 88),
                  ),
                  error: (err, _) => ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SizedBox(
                        height: MediaQuery.sizeOf(context).height,
                        child: EmptyState(
                          icon: Icons.error_outline,
                          title: 'Could not load order',
                          message: err.toString(),
                          actionLabel: 'Retry',
                          onAction: () =>
                              ref.invalidate(buyerOrderDetailProvider(orderId)),
                        ),
                      ),
                    ],
                  ),
                  data: (order) {
                    if (order == null) {
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height: MediaQuery.sizeOf(context).height,
                            child: const EmptyState(
                              icon: Icons.receipt_long_outlined,
                              title: 'Order not found',
                              message: 'We could not find this order in your history.',
                            ),
                          ),
                        ],
                      );
                    }

                    // Cancelled orders are not steps in the production timeline.
                    final activeIndex = _timelineSteps.indexOf(order.status);

                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Row(
                              children: [
                                DemoImage(
                                  silhouette: order.silhouette,
                                  imageAsset: order.imageAsset,
                                  size: 76,
                                  radius: AppSpacing.radiusMd,
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      StatusChip(status: order.status),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        order.productName,
                                        style: context.textTheme.titleMedium,
                                      ),
                                      Text(
                                        'Size ${order.size} · Qty ${order.quantity}',
                                        style: context.textTheme.bodyMedium,
                                      ),
                                      const SizedBox(height: AppSpacing.xxs),
                                      Text(
                                        'Estimated total ${AppFormatters.currency(order.sellingPrice)}',
                                        style: context.textTheme.labelLarge,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Production timeline',
                          style: context.textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        ...List.generate(_timelineSteps.length, (index) {
                          final step = _timelineSteps[index];
                          final reached = activeIndex >= index;
                          return Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: reached
                                        ? tokens.accent
                                        : tokens.surfaceSubtle,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    reached
                                        ? Icons.check
                                        : Icons.circle_outlined,
                                    size: 14,
                                    color: reached
                                        ? tokens.onAccent
                                        : tokens.inkSubtle,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.md),
                                Text(
                                  step.label,
                                  style: context.textTheme.bodyLarge?.copyWith(
                                    fontWeight: reached
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: reached
                                        ? tokens.ink
                                        : tokens.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Studio notes',
                          style: context.textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(order.notes, style: context.textTheme.bodyLarge),
                        if (order.referenceImagePath != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            order.referenceImageLabel ?? 'Reference artwork',
                            style: context.textTheme.titleMedium,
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
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Estimated delivery: ${AppFormatters.shortDate(order.deliveryDate)}',
                          style: context.textTheme.bodyMedium,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
