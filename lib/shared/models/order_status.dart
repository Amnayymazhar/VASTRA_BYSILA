/// The stages an order can move through while the studio fulfils it.
enum OrderStatus {
  pending,
  inProgress,
  qualityCheck,
  delivered,
  cancelled,
}

extension OrderStatusX on OrderStatus {
  /// Human-readable text for chips, filters, and order summaries.
  String get label {
    switch (this) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.inProgress:
        return 'In Progress';
      case OrderStatus.qualityCheck:
        return 'Quality Check';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  /// Delivered and cancelled orders no longer need active fulfilment.
  bool get isTerminal =>
      this == OrderStatus.delivered || this == OrderStatus.cancelled;
}
