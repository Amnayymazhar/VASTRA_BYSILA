import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/admin/dashboard/application/admin_dashboard_controller.dart';
import 'package:vastra_bysila/admin/orders/application/admin_orders_controller.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_responsive.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/utils/formatters.dart';
import 'package:vastra_bysila/core/widgets/demo_image.dart';
import 'package:vastra_bysila/core/widgets/empty_state.dart';
import 'package:vastra_bysila/core/widgets/icon_square_button.dart';
import 'package:vastra_bysila/core/widgets/skeleton_loader.dart';
import 'package:vastra_bysila/core/widgets/status_chip.dart';
import 'package:vastra_bysila/shared/models/order.dart';
import 'package:vastra_bysila/shared/models/order_status.dart';

final _adminOrderSearchProvider = StateProvider<String>((ref) => '');

class AdminOrdersPage extends ConsumerWidget {
  const AdminOrdersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allOrdersAsync = ref.watch(adminAllOrdersProvider);
    final ordersAsync = ref.watch(adminFilteredOrdersProvider);
    final selectedFilter = ref.watch(adminOrderFilterProvider);
    final searchQuery = ref
        .watch(_adminOrderSearchProvider)
        .trim()
        .toLowerCase();
    final tokens = context.tokens;
    final responsive = AppResponsive.of(context);
    final animationsEnabled =
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

    final allOrders = allOrdersAsync.valueOrNull ?? const <CustomOrder>[];
    final statusCounts = <OrderStatus, int>{
      for (final s in OrderStatus.values) s: 0,
    };
    for (final o in allOrders) {
      statusCounts[o.status] = (statusCounts[o.status] ?? 0) + 1;
    }

    final bottomPad = responsive.isTablet
        ? AppSpacing.xl
        : AppSpacing.floatingNavClearance;

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        bottom: false,
        child: ResponsiveCenter(
          child: Column(
            children: [
              // Header
              Padding(
                padding: EdgeInsets.fromLTRB(
                  responsive.horizontalPadding,
                  AppSpacing.sm,
                  responsive.horizontalPadding,
                  AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Order Queue',
                            style: context.textTheme.headlineMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${allOrders.length} total studio orders',
                            style: context.textTheme.bodyMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    IconSquareButton(
                      icon: Icons.add_rounded,
                      tooltip: 'Add manual order',
                      backgroundColor: tokens.accent,
                      foregroundColor: tokens.onAccent,
                      onPressed: () => context.push(AppRoutes.adminOrderForm),
                    ),
                  ],
                ),
              ),
              // Search row
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: responsive.horizontalPadding,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (v) =>
                            ref.read(_adminOrderSearchProvider.notifier).state =
                                v,
                        decoration: InputDecoration(
                          hintText: 'Search customer, @handle, or ID...',
                          hintStyle: context.textTheme.bodyMedium?.copyWith(
                            color: tokens.inkSubtle,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            color: tokens.inkMuted,
                          ),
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
                    if (selectedFilter != null || searchQuery.isNotEmpty) ...[
                      const SizedBox(width: AppSpacing.xs),
                      IconSquareButton(
                        icon: Icons.refresh_rounded,
                        tooltip: 'Reset filters',
                        onPressed: () {
                          ref.read(adminOrderFilterProvider.notifier).state =
                              null;
                          ref.read(_adminOrderSearchProvider.notifier).state =
                              '';
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              // Filter pills
              SizedBox(
                height: 44,
                child: ListView(
                  padding: EdgeInsets.symmetric(
                    horizontal: responsive.horizontalPadding,
                  ),
                  scrollDirection: Axis.horizontal,
                  children: [
                    _StatusFilterPill(
                      label: 'All',
                      count: allOrders.length,
                      selected: selectedFilter == null,
                      onTap: () =>
                          ref.read(adminOrderFilterProvider.notifier).state =
                              null,
                    ),
                    ...OrderStatus.values.map(
                      (status) => _StatusFilterPill(
                        label: status.label,
                        count: statusCounts[status] ?? 0,
                        selected: selectedFilter == status,
                        onTap: () =>
                            ref.read(adminOrderFilterProvider.notifier).state =
                                status,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              // Orders list / responsive grid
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
                        ref.invalidate(adminAllOrdersProvider);
                        await ref.read(adminAllOrdersProvider.future);
                      },
                      child: ordersAsync.when(
                        loading: () => ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.symmetric(
                            horizontal: responsive.horizontalPadding,
                          ),
                          itemCount: 4,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (_, _) => const SkeletonBox(height: 88),
                        ),
                        error: (err, _) => scrollableMessage(
                          EmptyState(
                            icon: Icons.error_outline,
                            title: 'Could not load orders',
                            message: err.toString(),
                            actionLabel: 'Retry',
                            onAction: () =>
                                ref.invalidate(adminAllOrdersProvider),
                          ),
                        ),
                        data: (orders) {
                          final filtered = searchQuery.isEmpty
                              ? orders
                              : orders.where((o) {
                                  return o.customerName.toLowerCase().contains(
                                        searchQuery,
                                      ) ||
                                      o.customerHandle.toLowerCase().contains(
                                        searchQuery,
                                      ) ||
                                      o.productName.toLowerCase().contains(
                                        searchQuery,
                                      ) ||
                                      o.id.toLowerCase().contains(searchQuery);
                                }).toList();

                          if (filtered.isEmpty) {
                            return scrollableMessage(
                              EmptyState(
                                icon: Icons.inbox_outlined,
                                title: 'No matching orders',
                                message: 'Switch status filter, clear search, or log a new Instagram DM order.',
                                actionLabel: 'Show All',
                                onAction: () {
                                  ref
                                          .read(
                                            adminOrderFilterProvider.notifier,
                                          )
                                          .state =
                                      null;
                                  ref
                                          .read(
                                            _adminOrderSearchProvider.notifier,
                                          )
                                          .state =
                                      '';
                                },
                              ),
                            );
                          }

                          return LayoutBuilder(
                            builder: (context, constraints) {
                              final useTwoColumns =
                                  constraints.maxWidth >= 760 &&
                                  !responsive.isLargeText;
                              if (useTwoColumns) {
                                return GridView.builder(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: EdgeInsets.fromLTRB(
                                    responsive.horizontalPadding,
                                    AppSpacing.sm,
                                    responsive.horizontalPadding,
                                    bottomPad,
                                  ),
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        crossAxisSpacing: AppSpacing.md,
                                        mainAxisSpacing: AppSpacing.md,
                                        mainAxisExtent:
                                            204 *
                                            responsive.textScale.clamp(
                                              1.0,
                                              1.4,
                                            ),
                                      ),
                                  itemCount: filtered.length,
                                  itemBuilder: (context, index) {
                                    final tile = _AdminOrderTile(
                                      order: filtered[index],
                                    );
                                    if (!animationsEnabled || index >= 8) {
                                      return tile;
                                    }
                                    return tile
                                        .animate(
                                          delay: AppMotion.staggerStep * index,
                                        )
                                        .fadeIn(
                                          duration: AppMotion.medium,
                                          curve: AppMotion.easeOut,
                                        )
                                        .slideY(
                                          begin: 0.06,
                                          duration: AppMotion.medium,
                                          curve: AppMotion.easeOutQuart,
                                        );
                                  },
                                );
                              }

                              return ListView.separated(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: EdgeInsets.fromLTRB(
                                  responsive.horizontalPadding,
                                  AppSpacing.sm,
                                  responsive.horizontalPadding,
                                  bottomPad,
                                ),
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: AppSpacing.sm),
                                itemBuilder: (context, index) {
                                  final tile = _AdminOrderTile(
                                    order: filtered[index],
                                  );
                                  if (!animationsEnabled || index >= 8) {
                                    return tile;
                                  }
                                  return tile
                                      .animate(
                                        delay: AppMotion.staggerStep * index,
                                      )
                                      .fadeIn(
                                        duration: AppMotion.medium,
                                        curve: AppMotion.easeOut,
                                      )
                                      .slideX(
                                        begin: 0.08,
                                        duration: AppMotion.medium,
                                        curve: AppMotion.easeOutQuart,
                                      );
                                },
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
      ),
    );
  }
}

class _StatusFilterPill extends StatelessWidget {
  const _StatusFilterPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.xs),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.resolve(context, AppMotion.fast),
          curve: AppMotion.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? tokens.accent : tokens.surfaceSubtle,
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: context.textTheme.labelMedium?.copyWith(
                  color: selected ? tokens.onAccent : tokens.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? tokens.onAccent.withValues(alpha: 0.2)
                      : tokens.surface,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: Text(
                  '$count',
                  style: context.textTheme.labelMedium?.copyWith(
                    fontSize: 11,
                    color: selected ? tokens.onAccent : tokens.inkMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminOrderTile extends StatefulWidget {
  const _AdminOrderTile({required this.order});

  final CustomOrder order;

  @override
  State<_AdminOrderTile> createState() => _AdminOrderTileState();
}

class _AdminOrderTileState extends State<_AdminOrderTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final order = widget.order;
    final responsive = AppResponsive.of(context);
    final duration = AppMotion.resolve(context, AppMotion.fast);

    final dueText = order.isOverdue
        ? 'Overdue · ${AppFormatters.monthDay(order.deliveryDate)}'
        : order.isDueSoon
        ? 'Due soon · ${AppFormatters.monthDay(order.deliveryDate)}'
        : 'Due ${AppFormatters.monthDay(order.deliveryDate)}';

    final dueColor = order.isOverdue
        ? tokens.statusAlertFg
        : order.isDueSoon
        ? tokens.statusPendingFg
        : tokens.inkMuted;

    final showThumb = !responsive.isExtraNarrow;

    return AnimatedScale(
      scale: _pressed ? 0.98 : 1.0,
      duration: duration,
      curve: AppMotion.easeOut,
      child: Material(
        color: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          side: BorderSide(color: tokens.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          onTap: () => context.push('/admin/orders/${order.id}'),
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showThumb) ...[
                  Hero(
                    tag: 'admin-order-${order.id}',
                    child: DemoImage(
                      silhouette: order.silhouette,
                      imageAsset: order.imageAsset,
                      size: 64,
                      radius: AppSpacing.radiusMd,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: 4,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            '${order.id} · ${order.source == OrderSource.instagram ? 'Instagram' : 'App'}',
                            style: context.textTheme.labelMedium,
                          ),
                          StatusChip(
                            status: order.status,
                            isOverdue: order.isOverdue,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${order.customerName} (${order.customerHandle})',
                        style: context.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${order.productName} · ${order.size} × ${order.quantity}',
                        style: context.textTheme.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: 4,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            dueText,
                            style: context.textTheme.labelMedium?.copyWith(
                              color: dueColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${AppFormatters.currency(order.sellingPrice)} (+${AppFormatters.currency(order.profit)})',
                            style: context.textTheme.labelLarge,
                          ),
                        ],
                      ),
                    ],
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
