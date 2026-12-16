import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/utils/formatters.dart';
import 'package:vastra_bysila/core/widgets/demo_image.dart';
import 'package:vastra_bysila/core/widgets/empty_state.dart';
import 'package:vastra_bysila/core/widgets/status_chip.dart';
import 'package:vastra_bysila/public/orders/application/buyer_orders_controller.dart';
import 'package:vastra_bysila/shared/models/order.dart';
import 'package:vastra_bysila/shared/models/order_status.dart';

class BuyerOrdersPage extends ConsumerWidget {
  const BuyerOrdersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(buyerOrdersProvider);
    final tokens = context.tokens;
    final animationsEnabled =
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(
        title: Text('My Orders', style: context.textTheme.titleLarge),
        centerTitle: true,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: tokens.background,
      ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(buyerOrdersProvider);
            await ref.read(buyerOrdersProvider.future);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Stats header
              SliverToBoxAdapter(
                child: _OrdersStatsHeader(ordersAsync: ordersAsync)
                    .animate(delay: const Duration(milliseconds: 100))
                    .fadeIn(
                      duration: AppMotion.medium,
                      curve: AppMotion.easeOut,
                    )
                    .slideY(
                      begin: -0.15,
                      duration: AppMotion.medium,
                      curve: AppMotion.easeOut,
                    ),
              ),
              // Orders list
              ordersAsync.when(
                loading: () => SliverToBoxAdapter(
                  child: Column(
                    children: List.generate(
                      3,
                      (i) => _OrderTileSkeleton()
                          .animate(delay: Duration(milliseconds: 200 + i * 100))
                          .fadeIn(duration: AppMotion.medium)
                          .slideX(begin: 0.15, duration: AppMotion.medium),
                    ),
                  ),
                ),
                error: (err, _) => SliverToBoxAdapter(
                  child:
                      EmptyState(
                            icon: Icons.error_outline,
                            title: 'Could not load orders',
                            message: err.toString(),
                            actionLabel: 'Retry',
                            onAction: () => ref.invalidate(buyerOrdersProvider),
                          )
                          .animate()
                          .fadeIn(duration: AppMotion.medium)
                          .slideY(begin: 0.1, duration: AppMotion.medium),
                ),
                data: (orders) {
                  if (orders.isEmpty) {
                    return SliverToBoxAdapter(
                      child:
                          EmptyState(
                                icon: Icons.receipt_long_outlined,
                                title: 'No orders yet',
                                message: 'Pick a garment from the catalog to start a custom piece.',
                                actionLabel: 'Browse Catalog',
                                onAction: () =>
                                    context.go(AppRoutes.buyerCatalog),
                              )
                              .animate()
                              .fadeIn(duration: AppMotion.medium)
                              .slideY(begin: 0.1, duration: AppMotion.medium)
                              .scale(
                                begin: const Offset(0.95, 0.95),
                                duration: AppMotion.medium,
                              ),
                    );
                  }
                  return SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final order = orders[index];
                      final delay = animationsEnabled
                          ? Duration(milliseconds: 200 + index * 80)
                          : Duration.zero;
                      return _BuyerOrderTile(order: order)
                          .animate(delay: delay)
                          .fadeIn(
                            duration: AppMotion.medium,
                            curve: AppMotion.easeOut,
                          )
                          .slideX(
                            begin: 0.15,
                            duration: AppMotion.medium,
                            curve: AppMotion.easeOut,
                          )
                          .scale(
                            begin: const Offset(0.97, 0.97),
                            end: const Offset(1.0, 1.0),
                            duration: AppMotion.medium,
                          );
                    }, childCount: orders.length),
                  );
                },
              ),
              // Bottom padding for floating nav
              SliverPadding(
                padding: const EdgeInsets.only(
                  bottom: AppSpacing.floatingNavClearance,
                ),
                sliver: const SliverToBoxAdapter(child: SizedBox.shrink()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrdersStatsHeader extends StatelessWidget {
  const _OrdersStatsHeader({required this.ordersAsync});

  final AsyncValue<List<CustomOrder>> ordersAsync;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final orders = ordersAsync.valueOrNull ?? [];
    final pending = orders
        .where(
          (o) =>
              o.status == OrderStatus.pending ||
              o.status == OrderStatus.inProgress,
        )
        .length;
    final completed = orders
        .where((o) => o.status == OrderStatus.delivered)
        .length;
    final total = orders.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(color: tokens.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: _StatItem(
                label: 'Total',
                value: '$total',
                icon: Icons.receipt_long_rounded,
                color: tokens.ink,
              ),
            ),
            _VerticalDivider(),
            Expanded(
              child: _StatItem(
                label: 'Active',
                value: '$pending',
                icon: Icons.local_shipping_outlined,
                color: tokens.statusProgressFg,
              ),
            ),
            _VerticalDivider(),
            Expanded(
              child: _StatItem(
                label: 'Completed',
                value: '$completed',
                icon: Icons.check_circle_rounded,
                color: tokens.statusReadyFg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Column(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
          child: Icon(icon, size: 22, color: color),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          value,
          style: context.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: tokens.ink,
          ),
        ),
        Text(
          label,
          style: context.textTheme.labelMedium?.copyWith(
            color: tokens.inkMuted,
          ),
        ),
      ],
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      height: 56,
      width: 1,
      color: tokens.border,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
    );
  }
}

class _OrderTileSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Card(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: tokens.surfaceSubtle,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 14,
                    width: 80,
                    decoration: BoxDecoration(
                      color: tokens.surfaceSubtle,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 18,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: tokens.surfaceSubtle,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: 12,
                    width: 140,
                    decoration: BoxDecoration(
                      color: tokens.surfaceSubtle,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BuyerOrderTile extends StatelessWidget {
  const _BuyerOrderTile({required this.order});

  final CustomOrder order;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final animationsEnabled =
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

    return Card(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        side: BorderSide(color: tokens.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        onTap: () => context.push('/buyer/orders/${order.id}'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              // Product image with hero animation
              Hero(
                tag: 'order-${order.id}',
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    boxShadow: [
                      BoxShadow(
                        color: tokens.ink.withValues(alpha: 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    child: DemoImage(
                      silhouette: order.silhouette,
                      imageAsset: order.imageAsset,
                      backgroundColor: tokens.surfaceSubtle,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              // Order details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            order.id,
                            style: context.textTheme.labelMedium?.copyWith(
                              color: tokens.inkSubtle,
                              fontFamily: 'monospace',
                              letterSpacing: 0.3,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        StatusChip(status: order.status),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      order.productName,
                      style: context.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Row(
                      children: [
                        Icon(
                          Icons.straighten_rounded,
                          size: 13,
                          color: tokens.inkMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Size ${order.size}',
                          style: context.textTheme.bodySmall?.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Icon(
                          Icons.numbers_rounded,
                          size: 13,
                          color: tokens.inkMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Qty ${order.quantity}',
                          style: context.textTheme.bodySmall?.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: 13,
                          color: tokens.inkMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Est. ${AppFormatters.monthDay(order.deliveryDate)}',
                          style: context.textTheme.bodySmall?.copyWith(
                            color: tokens.inkMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    if (order.notes.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        decoration: BoxDecoration(
                          color: tokens.surfaceSubtle,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusSm,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.note_alt_outlined,
                              size: 13,
                              color: tokens.inkMuted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                order.notes,
                                style: context.textTheme.bodySmall?.copyWith(
                                  color: tokens.inkMuted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              // Chevron
              animationsEnabled
                  ? Icon(
                          Icons.chevron_right_rounded,
                          color: tokens.inkSubtle,
                          size: 24,
                        )
                        .animate(
                          onPlay: (controller) =>
                              controller.repeat(reverse: true),
                        )
                        .shimmer(
                          duration: Duration(milliseconds: 1500),
                          color: tokens.ink.withValues(alpha: 0.3),
                        )
                  : Icon(
                      Icons.chevron_right_rounded,
                      color: tokens.inkSubtle,
                      size: 24,
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
