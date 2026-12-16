/// Holds the cost, markup, selling price, and resulting profit for an order.
class PriceBreakdown {
  const PriceBreakdown({
    required this.cost,
    required this.profitPercent,
    required this.sellingPrice,
    required this.profit,
  });

  final double cost;
  final double profitPercent;
  final double sellingPrice;
  final double profit;
}

/// Calculates markup-based pricing while preventing negative inputs.
PriceBreakdown calculateOrderPricing({
  required double cost,
  required double profitPercent,
}) {
  // Invalid negative values should not produce a negative cost or discount.
  final safeCost = cost < 0 ? 0.0 : cost;
  final safePercent = profitPercent < 0 ? 0.0 : profitPercent;
  final sellingPrice = safeCost + (safeCost * safePercent / 100);
  final profit = sellingPrice - safeCost;
  return PriceBreakdown(
    cost: safeCost,
    profitPercent: safePercent,
    sellingPrice: sellingPrice,
    profit: profit,
  );
}
