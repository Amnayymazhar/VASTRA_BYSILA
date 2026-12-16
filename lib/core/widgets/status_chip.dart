import 'package:flutter/material.dart';
import 'package:vastra_bysila/core/theme/app_spacing.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';
import 'package:vastra_bysila/shared/models/order_status.dart';

/// Shows an order's status using the matching theme colors.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.status,
    this.isOverdue = false,
  });

  final OrderStatus status;
  final bool isOverdue;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    final Color fg;
    final Color bg;
    final String text;

    // Overdue takes visual priority unless the order is already finished.
    if (isOverdue && !status.isTerminal) {
      fg = tokens.statusAlertFg;
      bg = tokens.statusAlertBg;
      text = 'Overdue';
    } else {
      text = status.label;
      switch (status) {
        case OrderStatus.pending:
          fg = tokens.statusPendingFg;
          bg = tokens.statusPendingBg;
        case OrderStatus.inProgress:
          fg = tokens.statusProgressFg;
          bg = tokens.statusProgressBg;
        case OrderStatus.qualityCheck:
          fg = tokens.statusReadyFg;
          bg = tokens.statusReadyBg;
        case OrderStatus.delivered:
          fg = tokens.statusDeliveredFg;
          bg = tokens.statusDeliveredBg;
        case OrderStatus.cancelled:
          fg = tokens.statusAlertFg;
          bg = tokens.statusAlertBg;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs + 1,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Text(
        text,
        style: context.textTheme.labelMedium?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
