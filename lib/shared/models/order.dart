import 'package:vastra_bysila/shared/models/delivery_address.dart';
import 'package:vastra_bysila/shared/models/order_status.dart';
import 'package:vastra_bysila/shared/models/product.dart';
import 'package:vastra_bysila/shared/utils/pricing.dart';

enum OrderSource { app, instagram }

/// An order record shared by customer and studio workflows.
class CustomOrder {
  const CustomOrder({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.customerHandle,
    required this.source,
    required this.productName,
    required this.silhouette,
    required this.size,
    required this.quantity,
    required this.notes,
    required this.status,
    required this.createdAt,
    required this.deliveryDate,
    required this.cost,
    required this.profitPercent,
    this.productId,
    this.imageAsset,
    this.referenceImagePath,
    this.referenceImageLabel,
    this.deliveryAddress,
  });

  final String id;
  final String customerId;
  final String customerName;
  final String customerHandle;
  final OrderSource source;
  final String? productId;
  final String productName;
  final GarmentSilhouette silhouette;
  final String size;
  final int quantity;
  final String notes;
  final OrderStatus status;
  final DateTime createdAt;
  final DateTime deliveryDate;
  final double cost;
  final double profitPercent;
  final String? imageAsset;
  final String? referenceImagePath;
  final String? referenceImageLabel;
  final DeliveryAddress? deliveryAddress;

  PriceBreakdown get pricing =>
      calculateOrderPricing(cost: cost, profitPercent: profitPercent);

  double get sellingPrice => pricing.sellingPrice;
  double get profit => pricing.profit;

  bool get isOverdue =>
      !status.isTerminal &&
      deliveryDate.isBefore(DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
      ));

  bool get isDueSoon {
    // Terminal or already-overdue orders should not also be marked "due soon".
    if (status.isTerminal || isOverdue) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = deliveryDate.difference(today).inDays;
    return diff >= 0 && diff <= 3;
  }

  CustomOrder copyWith({
    String? id,
    String? customerId,
    String? customerName,
    String? customerHandle,
    OrderSource? source,
    String? productId,
    String? productName,
    GarmentSilhouette? silhouette,
    String? size,
    int? quantity,
    String? notes,
    OrderStatus? status,
    DateTime? createdAt,
    DateTime? deliveryDate,
    double? cost,
    double? profitPercent,
    String? imageAsset,
    String? referenceImagePath,
    String? referenceImageLabel,
    DeliveryAddress? deliveryAddress,
  }) {
    return CustomOrder(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerHandle: customerHandle ?? this.customerHandle,
      source: source ?? this.source,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      silhouette: silhouette ?? this.silhouette,
      size: size ?? this.size,
      quantity: quantity ?? this.quantity,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      deliveryDate: deliveryDate ?? this.deliveryDate,
      cost: cost ?? this.cost,
      profitPercent: profitPercent ?? this.profitPercent,
      imageAsset: imageAsset ?? this.imageAsset,
      referenceImagePath: referenceImagePath ?? this.referenceImagePath,
      referenceImageLabel: referenceImageLabel ?? this.referenceImageLabel,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
    );
  }
}
