import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vastra_bysila/shared/models/delivery_address.dart';
import 'package:vastra_bysila/shared/models/order.dart';
import 'package:vastra_bysila/shared/models/order_status.dart';
import 'package:vastra_bysila/shared/models/product.dart';

// These helpers fail with a clear format error instead of silently coercing
// malformed Firestore data into a product or order.
String _requiredString(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is String) return value;
  throw FormatException('Firestore field "$field" must be a string.');
}

String? _optionalString(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value == null || value is String) return value as String?;
  throw FormatException('Firestore field "$field" must be a string or null.');
}

double _requiredDouble(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is num) return value.toDouble();
  throw FormatException('Firestore field "$field" must be a number.');
}

double? _optionalDouble(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value == null || value is num) return (value as num?)?.toDouble();
  throw FormatException('Firestore field "$field" must be a number or null.');
}

int _requiredInt(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is int) return value;
  throw FormatException('Firestore field "$field" must be an integer.');
}

int _optionalInt(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value == null) return 0;
  if (value is int) return value;
  throw FormatException('Firestore field "$field" must be an integer or null.');
}

bool _requiredBool(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is bool) return value;
  throw FormatException('Firestore field "$field" must be a boolean.');
}

List<String> _requiredStringList(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is! List) {
    throw FormatException('Firestore field "$field" must be a list.');
  }
  return value.map((item) {
    if (item is String) return item;
    throw FormatException('Firestore field "$field" must contain strings.');
  }).toList(growable: false);
}

T _enumValue<T extends Enum>(List<T> values, String name, String field) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  throw FormatException('Firestore field "$field" has an unknown value.');
}

DateTime _requiredDateTime(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value is Timestamp) return value.toDate();
  throw FormatException('Firestore field "$field" must be a timestamp.');
}

DateTime? _optionalDateTime(Map<String, dynamic> data, String field) {
  final value = data[field];
  if (value == null || value is Timestamp) return (value as Timestamp?)?.toDate();
  throw FormatException('Firestore field "$field" must be a timestamp or null.');
}

Product productFromFirestore(String id, Map<String, dynamic> data) {
  // The document ID is the app's product ID; the remaining values come from fields.
  return Product(
    id: id,
    name: _requiredString(data, 'name'),
    category: _requiredString(data, 'category'),
    audience: _requiredString(data, 'audience'),
    description: _requiredString(data, 'description'),
    basePrice: _requiredDouble(data, 'basePrice'),
    silhouette: _enumValue(
      GarmentSilhouette.values,
      _requiredString(data, 'silhouette'),
      'silhouette',
    ),
    availableSizes: _requiredStringList(data, 'availableSizes'),
    leadTimeDays: _requiredInt(data, 'leadTimeDays'),
    imageAsset: _requiredString(data, 'imageAsset'),
    galleryAssets: _requiredStringList(data, 'galleryAssets'),
    badge: _optionalString(data, 'badge'),
    rating: _optionalDouble(data, 'rating') ?? 0,
    reviewCount: _optionalInt(data, 'reviewCount'),
    compareAtPrice: _optionalDouble(data, 'compareAtPrice'),
    createdAt: _optionalDateTime(data, 'createdAt'),
    isActive: _requiredBool(data, 'isActive'),
  );
}

Map<String, dynamic> productToFirestore(Product product) => {
  'name': product.name,
  'category': product.category,
  'audience': product.audience,
  'description': product.description,
  'basePrice': product.basePrice,
  'silhouette': product.silhouette.name,
  'availableSizes': product.availableSizes,
  'leadTimeDays': product.leadTimeDays,
  'imageAsset': product.imageAsset,
  'galleryAssets': product.galleryAssets,
  'badge': product.badge,
  'rating': product.rating,
  'reviewCount': product.reviewCount,
  'compareAtPrice': product.compareAtPrice,
  if (product.createdAt != null)
    'createdAt': Timestamp.fromDate(product.createdAt!),
  'isActive': product.isActive,
};

CustomOrder orderFromFirestore(String id, Map<String, dynamic> data) {
  // Firestore timestamps and stored enum names are converted back to app types.
  return CustomOrder(
    id: id,
    customerId: _requiredString(data, 'customerId'),
    customerName: _requiredString(data, 'customerName'),
    customerHandle: _requiredString(data, 'customerHandle'),
    source: _enumValue(
      OrderSource.values,
      _requiredString(data, 'source'),
      'source',
    ),
    productId: _optionalString(data, 'productId'),
    productName: _requiredString(data, 'productName'),
    silhouette: _enumValue(
      GarmentSilhouette.values,
      _requiredString(data, 'silhouette'),
      'silhouette',
    ),
    size: _requiredString(data, 'size'),
    quantity: _requiredInt(data, 'quantity'),
    notes: _requiredString(data, 'notes'),
    status: _enumValue(
      OrderStatus.values,
      _requiredString(data, 'status'),
      'status',
    ),
    createdAt: _requiredDateTime(data, 'createdAt'),
    deliveryDate: _requiredDateTime(data, 'deliveryDate'),
    cost: _requiredDouble(data, 'cost'),
    profitPercent: _requiredDouble(data, 'profitPercent'),
    imageAsset: _optionalString(data, 'imageAsset'),
    referenceImagePath: _optionalString(data, 'referenceImagePath'),
    referenceImageLabel: _optionalString(data, 'referenceImageLabel'),
    deliveryAddress: _optionalDeliveryAddress(data, 'deliveryAddress'),
  );
}

DeliveryAddress? _optionalDeliveryAddress(
  Map<String, dynamic> data,
  String field,
) {
  final value = data[field];
  if (value == null) return null;
  if (value is Map<String, dynamic>) return DeliveryAddress.fromMap(value);
  throw FormatException('Firestore field "$field" must be a map or null.');
}

Map<String, dynamic> orderToFirestore(CustomOrder order) => {
  'customerId': order.customerId,
  'customerName': order.customerName,
  'customerHandle': order.customerHandle,
  'source': order.source.name,
  'productId': order.productId,
  'productName': order.productName,
  'silhouette': order.silhouette.name,
  'size': order.size,
  'quantity': order.quantity,
  'notes': order.notes,
  'status': order.status.name,
  'createdAt': Timestamp.fromDate(order.createdAt),
  'deliveryDate': Timestamp.fromDate(order.deliveryDate),
  'cost': order.cost,
  'profitPercent': order.profitPercent,
  'imageAsset': order.imageAsset,
  'referenceImagePath': order.referenceImagePath,
  'referenceImageLabel': order.referenceImageLabel,
  if (order.deliveryAddress != null)
    'deliveryAddress': order.deliveryAddress!.toMap(),
};
