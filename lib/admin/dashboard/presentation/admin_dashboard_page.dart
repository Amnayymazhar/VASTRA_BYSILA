import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:vastra_bysila/admin/dashboard/application/admin_dashboard_controller.dart';
import 'package:vastra_bysila/admin/orders/application/admin_orders_controller.dart';
import 'package:vastra_bysila/core/config/app_config.dart';
import 'package:vastra_bysila/core/motion/app_motion.dart';
import 'package:vastra_bysila/core/router/app_routes.dart';
import 'package:vastra_bysila/core/theme/app_responsive.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/core/utils/formatters.dart';
import 'package:vastra_bysila/core/widgets/demo_image.dart';
import 'package:vastra_bysila/core/widgets/empty_state.dart';
import 'package:vastra_bysila/core/widgets/section_header.dart';
import 'package:vastra_bysila/core/widgets/skeleton_loader.dart';
import 'package:vastra_bysila/core/widgets/status_chip.dart';
import 'package:vastra_bysila/shared/models/order.dart';
import 'package:vastra_bysila/shared/models/order_status.dart';

// Reference-inspired studio analytics palette
const Color _dashOrange = Color(0xFFFF6B2C);
const Color _dashNavy = Color(0xFF152238);
const Color _dashSlate = Color(0xFF94A3B8);
const Color _dashGreen = Color(0xFF10B981);

class AdminDashboardPage extends ConsumerStatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  ConsumerState<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends ConsumerState<AdminDashboardPage> {
  int _selectedChannel = -1; // -1 = all channels, 0 = IG, 1 = App, 2 = Pending
  int _timeframeIndex = 1; // 0: Daily, 1: Weekly, 2: Monthly, 3: Annually

  @override
  Widget build(BuildContext context) {
    final summaryAsync = ref.watch(adminDashboardProvider);
    final allOrders =
        ref.watch(adminAllOrdersProvider).valueOrNull ?? const <CustomOrder>[];
    final tokens = context.tokens;
    final responsive = AppResponsive.of(context);
    final animationsEnabled =
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);

    Widget animateSection(Widget child, int delayMs) {
      if (!animationsEnabled) return child;
      return child
          .animate(delay: Duration(milliseconds: delayMs))
          .fadeIn(duration: AppMotion.medium, curve: AppMotion.easeOut)
          .slideY(
            begin: 0.05,
            duration: AppMotion.medium,
            curve: AppMotion.easeOutQuart,
          );
    }

    final bottomPad = responsive.isTablet
        ? AppSpacing.xl
        : AppSpacing.floatingNavClearance;

    return Scaffold(
      backgroundColor: tokens.surfaceSubtle.withValues(alpha: 0.45),
      body: SafeArea(
        bottom: false,
        child: summaryAsync.when(
          loading: () => ResponsiveCenter(
            padding: EdgeInsets.all(responsive.horizontalPadding),
            child: const SkeletonList(itemCount: 4),
          ),
          error: (err, _) => EmptyState(
            icon: Icons.error_outline,
            title: 'Could not load dashboard',
            message: err.toString(),
            actionLabel: 'Retry',
            onAction: () => ref.invalidate(adminAllOrdersProvider),
          ),
          data: (summary) {
            final igCount = allOrders
                .where((o) => o.source == OrderSource.instagram)
                .length;
            final appCount = allOrders
                .where((o) => o.source == OrderSource.app)
                .length;
            final customCount = summary.inProgressCount + summary.pendingCount;

            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(adminAllOrdersProvider);
                await ref.read(adminAllOrdersProvider.future);
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: ResponsiveCenter(
                      padding: EdgeInsets.fromLTRB(
                        responsive.horizontalPadding,
                        AppSpacing.sm,
                        responsive.horizontalPadding,
                        bottomPad,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Studio Top Bar (GC Global Connect style)
                          animateSection(
                            _DashboardTopBar(
                              orderCount: allOrders.length,
                              onSettings: () =>
                                  context.go(AppRoutes.adminSettings),
                              onAddOrder: () =>
                                  context.push(AppRoutes.adminOrderForm),
                            ),
                            40,
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // 2. Top row: Semi-circle Arc Gauge + Quick Action Tiles
                          if (responsive.width >= 940 &&
                              !responsive.isLargeText)
                            animateSection(
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 6,
                                    child: Column(
                                      children: [
                                        _SalesGaugeCard(
                                          summary: summary,
                                          igCount: igCount,
                                          appCount: appCount,
                                          customCount: customCount,
                                          selectedIndex: _selectedChannel,
                                          onSelect: (idx) => setState(() {
                                            _selectedChannel =
                                                _selectedChannel == idx
                                                ? -1
                                                : idx;
                                          }),
                                        ),
                                        const SizedBox(height: AppSpacing.sm),
                                        _QuickInsightRow(
                                          onBillingTap: () =>
                                              context.go(AppRoutes.adminOrders),
                                          onCatalogTap: () => context.go(
                                            AppRoutes.adminProducts,
                                          ),
                                          onNewOrderTap: () => context.push(
                                            AppRoutes.adminOrderForm,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    flex: 5,
                                    child: _RevenueTrendCard(
                                      orders: allOrders,
                                      timeframeIndex: _timeframeIndex,
                                      onTimeframeChanged: (i) =>
                                          setState(() => _timeframeIndex = i),
                                    ),
                                  ),
                                ],
                              ),
                              110,
                            )
                          else ...[
                            animateSection(
                              _SalesGaugeCard(
                                summary: summary,
                                igCount: igCount,
                                appCount: appCount,
                                customCount: customCount,
                                selectedIndex: _selectedChannel,
                                onSelect: (idx) => setState(() {
                                  _selectedChannel = _selectedChannel == idx
                                      ? -1
                                      : idx;
                                }),
                              ),
                              100,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            animateSection(
                              _QuickInsightRow(
                                onBillingTap: () =>
                                    context.go(AppRoutes.adminOrders),
                                onCatalogTap: () =>
                                    context.go(AppRoutes.adminProducts),
                                onNewOrderTap: () =>
                                    context.push(AppRoutes.adminOrderForm),
                              ),
                              160,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            animateSection(
                              _RevenueTrendCard(
                                orders: allOrders,
                                timeframeIndex: _timeframeIndex,
                                onTimeframeChanged: (i) =>
                                    setState(() => _timeframeIndex = i),
                              ),
                              220,
                            ),
                          ],

                          const SizedBox(height: AppSpacing.md),

                          // 3. Bottom row: Stacked Pill Cohort Chart + Deliveries Due
                          if (responsive.width >= 940 &&
                              !responsive.isLargeText)
                            animateSection(
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 6,
                                    child: _OrderStatusCard(
                                      orders: allOrders,
                                      onViewOrders: () {
                                        ref
                                                .read(
                                                  adminOrderFilterProvider
                                                      .notifier,
                                                )
                                                .state =
                                            null;
                                        context.go(AppRoutes.adminOrders);
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    flex: 5,
                                    child: _DueThisWeekSection(
                                      orders: summary.dueThisWeek,
                                    ),
                                  ),
                                ],
                              ),
                              280,
                            )
                          else ...[
                            animateSection(
                              _OrderStatusCard(
                                orders: allOrders,
                                onViewOrders: () {
                                  ref
                                          .read(
                                            adminOrderFilterProvider.notifier,
                                          )
                                          .state =
                                      null;
                                  context.go(AppRoutes.adminOrders);
                                },
                              ),
                              280,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            animateSection(
                              _DueThisWeekSection(orders: summary.dueThisWeek),
                              340,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DashboardTopBar extends StatelessWidget {
  const _DashboardTopBar({
    required this.orderCount,
    required this.onSettings,
    required this.onAddOrder,
  });

  final int orderCount;
  final VoidCallback onSettings;
  final VoidCallback onAddOrder;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final responsive = AppResponsive.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: _dashOrange,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              'VS',
              style: context.textTheme.labelMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppConfig.appName,
                  style: context.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '$orderCount Studio Orders',
                  style: context.textTheme.labelMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (!responsive.isExtraNarrow) ...[
            IconButton(
              tooltip: 'Studio Settings',
              onPressed: onSettings,
              icon: Icon(Icons.settings_outlined, color: tokens.ink, size: 20),
            ),
            IconButton(
              tooltip: 'Add Manual Order',
              onPressed: onAddOrder,
              icon: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: _dashNavy,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                child: const Icon(
                  Icons.person_add_alt_1_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SalesGaugeCard extends StatelessWidget {
  const _SalesGaugeCard({
    required this.summary,
    required this.igCount,
    required this.appCount,
    required this.customCount,
    required this.selectedIndex,
    required this.onSelect,
  });

  final DashboardSummary summary;
  final int igCount;
  final int appCount;
  final int customCount;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final responsive = AppResponsive.of(context);
    final animDuration = AppMotion.resolve(context, AppMotion.slow);

    final totalOrders = igCount + appCount;
    final safeTotal = totalOrders == 0 ? 1 : totalOrders;
    final igFrac = (igCount / safeTotal).clamp(0.15, 0.75);
    final appFrac = (appCount / safeTotal).clamp(0.15, 0.75);
    final remFrac = (1.0 - igFrac - appFrac).clamp(0.1, 0.5);

    final centerHeadline = selectedIndex == 0
        ? '$igCount'
        : selectedIndex == 1
        ? '$appCount'
        : selectedIndex == 2
        ? '$customCount'
        : AppFormatters.compactCurrency(summary.totalRequestedValue);

    final centerSub = selectedIndex == 0
        ? 'Instagram DMs'
        : selectedIndex == 1
        ? 'App Orders'
        : selectedIndex == 2
        ? 'Active Tailoring'
        : 'Requested Value';

    final gaugeWidget = SizedBox(
      height: 148,
      width: 200,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: animDuration,
            curve: AppMotion.easeOutQuart,
            builder: (_, progress, _) => CustomPaint(
              size: const Size(200, 128),
              painter: _SegmentedArcPainter(
                progress: progress,
                segments: [
                  _ArcSegment(igFrac, _dashOrange, selectedIndex == 0),
                  _ArcSegment(appFrac, _dashNavy, selectedIndex == 1),
                  _ArcSegment(
                    remFrac,
                    _dashSlate.withValues(alpha: 0.45),
                    selectedIndex == 2,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AnimatedSwitcher(
              duration: AppMotion.resolve(context, AppMotion.fast),
              child: Column(
                key: ValueKey('$centerHeadline-$centerSub'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      centerHeadline,
                      style: context.textTheme.displayLarge?.copyWith(
                        fontSize: 28,
                        color: _dashNavy,
                      ),
                    ),
                  ),
                  Text(
                    centerSub,
                    style: context.textTheme.labelMedium?.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    final legendColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _GaugeLegendTile(
          color: _dashOrange,
          icon: Icons.camera_alt_outlined,
          label: 'Instagram',
          count: '$igCount',
          selected: selectedIndex == 0,
          onTap: () => onSelect(0),
        ),
        const SizedBox(height: AppSpacing.xs),
        _GaugeLegendTile(
          color: _dashNavy,
          icon: Icons.shopping_bag_outlined,
          label: 'App Store',
          count: '$appCount',
          selected: selectedIndex == 1,
          onTap: () => onSelect(1),
        ),
        const SizedBox(height: AppSpacing.xs),
        _GaugeLegendTile(
          color: _dashSlate,
          icon: Icons.content_cut_rounded,
          label: 'In Studio',
          count: '$customCount',
          selected: selectedIndex == 2,
          onTap: () => onSelect(2),
        ),
      ],
    );

    final stackGauge = responsive.isCompact || responsive.isLargeText;
    final gaugeHeading = responsive.isCompact || responsive.isLargeText
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: _dashNavy,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      Icons.pie_chart_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Order Request Pulse',
                      style: context.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Potential ${AppFormatters.compactCurrency(summary.potentialProfit)}',
                style: context.textTheme.labelMedium?.copyWith(
                  color: _dashGreen,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          )
        : Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: _dashNavy,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.pie_chart_rounded,
                  size: 14,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Order Request Pulse',
                  style: context.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Flexible(
                child: Text(
                  'Potential ${AppFormatters.compactCurrency(summary.potentialProfit)}',
                  style: context.textTheme.labelMedium?.copyWith(
                    color: _dashGreen,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          gaugeHeading,
          const SizedBox(height: AppSpacing.md),
          if (stackGauge) ...[
            Center(child: gaugeWidget),
            const SizedBox(height: AppSpacing.md),
            legendColumn,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 6, child: Center(child: gaugeWidget)),
                const SizedBox(width: AppSpacing.sm),
                Expanded(flex: 5, child: legendColumn),
              ],
            ),
        ],
      ),
    );
  }
}

class _ArcSegment {
  const _ArcSegment(this.fraction, this.color, this.selected);
  final double fraction;
  final Color color;
  final bool selected;
}

class _SegmentedArcPainter extends CustomPainter {
  const _SegmentedArcPainter({required this.progress, required this.segments});

  final double progress;
  final List<_ArcSegment> segments;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 6);
    final radius = math.min(size.width / 2 - 14, size.height - 16);
    const gapAngle = 0.07;
    final totalSweep = math.pi * progress;
    double startAngle = math.pi;

    for (final seg in segments) {
      final sweep = (totalSweep * seg.fraction) - gapAngle;
      if (sweep <= 0.02) continue;
      final paint = Paint()
        ..color = seg.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = seg.selected ? 26 : 22
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        false,
        paint,
      );
      startAngle += sweep + gapAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _SegmentedArcPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.segments != segments;
}

class _GaugeLegendTile extends StatelessWidget {
  const _GaugeLegendTile({
    required this.color,
    required this.icon,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final IconData icon;
  final String label;
  final String count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppMotion.resolve(context, AppMotion.fast),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
        child: Row(
          children: [
            Container(
              width: 3,
              height: 22,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: context.textTheme.labelMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(count, style: context.textTheme.titleMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickInsightRow extends StatelessWidget {
  const _QuickInsightRow({
    required this.onBillingTap,
    required this.onCatalogTap,
    required this.onNewOrderTap,
  });

  final VoidCallback onBillingTap;
  final VoidCallback onCatalogTap;
  final VoidCallback onNewOrderTap;

  @override
  Widget build(BuildContext context) {
    final responsive = AppResponsive.of(context);
    final tiles = [
      _QuickInsightTile(
        icon: Icons.receipt_long_rounded,
        label: 'Orders &\nMargin',
        onTap: onBillingTap,
      ),
      _QuickInsightTile(
        icon: Icons.checkroom_rounded,
        label: 'Studio\nCatalog',
        onTap: onCatalogTap,
      ),
      _QuickInsightTile(
        icon: Icons.add_chart_rounded,
        label: 'Log DM\nOrder',
        onTap: onNewOrderTap,
      ),
    ];

    if (responsive.isExtraNarrow || responsive.isLargeText) {
      return Column(
        children: [
          for (int i = 0; i < tiles.length; i++) ...[
            tiles[i],
            if (i < tiles.length - 1) const SizedBox(height: AppSpacing.xs),
          ],
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: tiles[0]),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: tiles[1]),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: tiles[2]),
      ],
    );
  }
}

class _QuickInsightTile extends StatefulWidget {
  const _QuickInsightTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  State<_QuickInsightTile> createState() => _QuickInsightTileState();
}

class _QuickInsightTileState extends State<_QuickInsightTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AnimatedScale(
      scale: _pressed ? 0.96 : 1.0,
      duration: AppMotion.resolve(context, AppMotion.fast),
      child: Material(
        color: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          side: BorderSide(color: tokens.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: _dashNavy,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(widget.icon, size: 16, color: Colors.white),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  style: context.textTheme.labelMedium?.copyWith(
                    color: _dashNavy,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                  maxLines: 2,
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

class _RevenueTrendCard extends StatelessWidget {
  const _RevenueTrendCard({
    required this.orders,
    required this.timeframeIndex,
    required this.onTimeframeChanged,
  });

  final List<CustomOrder> orders;
  final int timeframeIndex;
  final ValueChanged<int> onTimeframeChanged;

  static const _labels = ['Daily', 'Weekly', 'Monthly', 'Annually'];

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final now = DateTime.now();
    final periods = _periodStarts(now);
    final pts = List<double>.generate(periods.length, (index) {
      final start = periods[index];
      final end = index == periods.length - 1
          ? now.add(const Duration(microseconds: 1))
          : periods[index + 1];
      return orders
          .where(
            (order) =>
                order.status != OrderStatus.cancelled &&
                !order.createdAt.isBefore(start) &&
                order.createdAt.isBefore(end),
          )
          .fold<double>(0, (sum, order) => sum + order.sellingPrice);
    });
    final peak = pts.reduce(math.max);
    final periodOrders = orders.where((order) {
      final start = periods.first;
      return order.status != OrderStatus.cancelled &&
          !order.createdAt.isBefore(start) &&
          !order.createdAt.isAfter(now);
    });
    final periodRevenue = periodOrders.fold<double>(
      0,
      (sum, order) => sum + order.sellingPrice,
    );
    final periodProfit = periodOrders.fold<double>(
      0,
      (sum, order) => sum + order.profit,
    );
    final marginPct = periodRevenue > 0
        ? (periodProfit / periodRevenue) * 100
        : 0;
    final xLabels = periods.map(_periodLabel).toList(growable: false);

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
          // Timeframe switcher pills
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_labels.length, (i) {
                final active = i == timeframeIndex;
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                    onTap: () => onTimeframeChanged(i),
                    child: AnimatedContainer(
                      duration: AppMotion.resolve(context, AppMotion.fast),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: active ? _dashNavy : Colors.transparent,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                      ),
                      child: Text(
                        _labels[i],
                        style: context.textTheme.labelMedium?.copyWith(
                          color: active ? Colors.white : tokens.inkMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          // Dark navy floating callout card (matching reference tooltip)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: _dashNavy,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Peak ${AppFormatters.compactCurrency(peak)}',
                      style: context.textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _dashGreen,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                      ),
                      child: Text(
                        '${marginPct.toStringAsFixed(1)}% potential margin',
                        style: context.textTheme.labelMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (periodRevenue == 0)
            const SizedBox(
              height: 145,
              child: Center(child: Text('No order value in this period.')),
            )
          else
            SizedBox(
              height: 145,
              child: LineChart(
              duration: AppMotion.resolve(context, AppMotion.medium),
              curve: AppMotion.easeOut,
              LineChartData(
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      getTitlesWidget: (val, _) {
                        final idx = val.toInt();
                        if (idx < 0 || idx >= xLabels.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              xLabels[idx],
                              style: context.textTheme.labelMedium?.copyWith(
                                fontSize: 10,
                                color: tokens.inkSubtle,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: List.generate(
                      pts.length,
                      (i) => FlSpot(i.toDouble(), pts[i]),
                    ),
                    isCurved: true,
                    color: _dashOrange,
                    barWidth: 2.5,
                    dotData: FlDotData(
                      show: true,
                      checkToShowDot: (spot, _) => spot.x == 4,
                      getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                        radius: 4.5,
                        color: Colors.white,
                        strokeWidth: 2.5,
                        strokeColor: _dashNavy,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          _dashOrange.withValues(alpha: 0.22),
                          _dashOrange.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              ),
            ),
        ],
      ),
    );
  }

  List<DateTime> _periodStarts(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    switch (timeframeIndex) {
      case 0:
        return List.generate(
          7,
          (index) => today.subtract(Duration(days: 6 - index)),
        );
      case 1:
        final monday = today.subtract(Duration(days: today.weekday - 1));
        return List.generate(
          7,
          (index) => monday.subtract(Duration(days: 7 * (6 - index))),
        );
      case 2:
        return List.generate(
          7,
          (index) => DateTime(now.year, now.month - (6 - index), 1),
        );
      case 3:
        return List.generate(
          7,
          (index) => DateTime(now.year - (6 - index), 1, 1),
        );
      default:
        throw RangeError.index(timeframeIndex, _labels);
    }
  }

  String _periodLabel(DateTime date) {
    return switch (timeframeIndex) {
      0 => DateFormat('E').format(date),
      1 => DateFormat('M/d').format(date),
      2 => DateFormat('MMM').format(date),
      3 => DateFormat('yy').format(date),
      _ => throw RangeError.index(timeframeIndex, _labels),
    };
  }
}

class _OrderStatusCard extends StatelessWidget {
  const _OrderStatusCard({
    required this.orders,
    required this.onViewOrders,
  });

  final List<CustomOrder> orders;
  final VoidCallback onViewOrders;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final responsive = AppResponsive.of(context);
    final counts = {
      for (final status in OrderStatus.values)
        status: orders.where((order) => order.status == status).length,
    };
    final denominator = orders.isEmpty ? 1 : orders.length;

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
            children: [
              Expanded(
                child: Text(
                  'Orders by status',
                  style: context.textTheme.titleMedium,
                ),
              ),
              TextButton(
                onPressed: onViewOrders,
                child: const Text('View all'),
              ),
            ],
          ),
          if (orders.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text(
                'Orders will appear here when customers submit requests.',
                style: context.textTheme.bodyMedium,
              ),
            )
          else
            ...OrderStatus.values.map((status) {
              final count = counts[status]!;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    SizedBox(
                      width: responsive.isCompact || responsive.isLargeText
                          ? 84
                          : 112,
                      child: Text(
                        status.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: count / denominator,
                        color: tokens.accent,
                        backgroundColor: tokens.surfaceSubtle,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    SizedBox(
                      width: 28,
                      child: Text('$count', textAlign: TextAlign.end),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _DueThisWeekSection extends StatelessWidget {
  const _DueThisWeekSection({required this.orders});

  final List<CustomOrder> orders;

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
          SectionHeader(
            title: 'Deliveries due this week',
            actionLabel: 'All orders',
            onAction: () => context.go(AppRoutes.adminOrders),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (orders.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text(
                'No deliveries due in the next 7 days.',
                style: context.textTheme.bodyMedium,
              ),
            )
          else
            ...orders.map(
              (order) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Material(
                  color: tokens.surfaceSubtle.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    onTap: () => context.push('/admin/orders/${order.id}'),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Row(
                        children: [
                          DemoImage(
                            silhouette: order.silhouette,
                            imageAsset: order.imageAsset,
                            size: 46,
                            radius: AppSpacing.radiusSm,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${order.customerName} · ${order.productName}',
                                  style: context.textTheme.titleMedium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Wrap(
                                  spacing: AppSpacing.xs,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      'Due ${AppFormatters.monthDay(order.deliveryDate)}',
                                      style: context.textTheme.bodyMedium,
                                    ),
                                    StatusChip(
                                      status: order.status,
                                      isOverdue: order.isOverdue,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: tokens.inkMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
