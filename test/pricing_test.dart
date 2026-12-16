import 'package:flutter_test/flutter_test.dart';
import 'package:vastra_bysila/shared/utils/pricing.dart';

void main() {
  test('calculateOrderPricing computes sellingPrice and profit', () {
    final result = calculateOrderPricing(cost: 100, profitPercent: 50);
    expect(result.sellingPrice, 150);
    expect(result.profit, 50);
  });

  test('calculateOrderPricing clamps negative inputs to zero', () {
    final result = calculateOrderPricing(cost: -20, profitPercent: -10);
    expect(result.sellingPrice, 0);
    expect(result.profit, 0);
  });
}
