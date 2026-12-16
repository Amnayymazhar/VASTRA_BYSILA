import 'package:flutter_test/flutter_test.dart';
import 'package:vastra_bysila/firebase/firestore/firestore_mappers.dart';
import 'package:vastra_bysila/shared/models/delivery_address.dart';
import 'package:vastra_bysila/shared/models/order.dart';
import 'package:vastra_bysila/shared/models/order_status.dart';
import 'package:vastra_bysila/shared/models/product.dart';

void main() {
  test('product Firestore conversion preserves fields and document ID', () {
    final product = Product(
      id: 'prod-123',
      name: 'Studio Hoodie',
      category: 'Outerwear',
      audience: 'Everyone',
      description: 'Custom fleece hoodie',
      basePrice: 75,
      silhouette: GarmentSilhouette.hoodie,
      availableSizes: ['S', 'M', 'L'],
      leadTimeDays: 7,
      galleryAssets: ['assets/images/hoodie.jpg'],
      badge: 'New',
      rating: 4.7,
      reviewCount: 18,
      compareAtPrice: 90,
      createdAt: DateTime.utc(2026, 12, 12),
      isActive: false,
    );

    final restored = productFromFirestore(
      product.id,
      productToFirestore(product),
    );

    expect(restored.id, product.id);
    expect(restored.name, product.name);
    expect(restored.silhouette, product.silhouette);
    expect(restored.availableSizes, product.availableSizes);
    expect(restored.galleryAssets, product.galleryAssets);
    expect(restored.compareAtPrice, product.compareAtPrice);
    expect(restored.createdAt!.isAtSameMomentAs(product.createdAt!), isTrue);
    expect(restored.isActive, isFalse);
  });

  test('product conversion rejects malformed Firestore fields', () {
    final data = productToFirestore(
      const Product(
        id: 'prod-123',
        name: 'Studio Hoodie',
        category: 'Outerwear',
        audience: 'Everyone',
        description: 'Custom fleece hoodie',
        basePrice: 75,
        silhouette: GarmentSilhouette.hoodie,
        availableSizes: ['S', 'M', 'L'],
        leadTimeDays: 7,
      ),
    )..['availableSizes'] = ['S', 42];

    expect(() => productFromFirestore('prod-123', data), throwsFormatException);
  });

  test('products without review data default to no published ratings', () {
    final data =
        productToFirestore(
            const Product(
              id: 'prod-123',
              name: 'Studio Hoodie',
              category: 'Outerwear',
              audience: 'Everyone',
              description: 'Custom fleece hoodie',
              basePrice: 75,
              silhouette: GarmentSilhouette.hoodie,
              availableSizes: ['S', 'M', 'L'],
              leadTimeDays: 7,
            ),
          )
          ..remove('rating')
          ..remove('reviewCount');

    final restored = productFromFirestore('prod-123', data);

    expect(restored.rating, 0);
    expect(restored.reviewCount, 0);
  });

  test('order Firestore conversion preserves enums and timestamps', () {
    final createdAt = DateTime.utc(2026, 12, 11, 8);
    final deliveryDate = createdAt.add(const Duration(days: 5));
    final order = CustomOrder(
      id: 'order-123',
      customerId: 'user-123',
      customerName: 'Customer',
      customerHandle: 'customer@example.com',
      source: OrderSource.app,
      productId: 'prod-123',
      productName: 'Studio Hoodie',
      silhouette: GarmentSilhouette.hoodie,
      size: 'M',
      quantity: 2,
      notes: 'Small chest print',
      status: OrderStatus.inProgress,
      createdAt: createdAt,
      deliveryDate: deliveryDate,
      cost: 90,
      profitPercent: 66.67,
      imageAsset: 'assets/images/hoodie.jpg',
      referenceImagePath: 'order-references/user-123/ref.jpg',
      referenceImageLabel: 'ref.jpg',
      deliveryAddress: const DeliveryAddress(
        recipientName: 'Customer',
        phone: '+92 300 1234567',
        addressLine1: '12 Main Street',
        addressLine2: 'Apartment 4',
        city: 'Lahore',
        state: 'Punjab',
        postalCode: '54000',
        country: 'Pakistan',
      ),
    );

    final restored = orderFromFirestore(order.id, orderToFirestore(order));

    expect(restored.id, order.id);
    expect(restored.customerId, order.customerId);
    expect(restored.source, order.source);
    expect(restored.status, order.status);
    expect(restored.createdAt.isAtSameMomentAs(createdAt), isTrue);
    expect(restored.deliveryDate.isAtSameMomentAs(deliveryDate), isTrue);
    expect(restored.referenceImagePath, order.referenceImagePath);
    expect(restored.deliveryAddress?.toMap(), order.deliveryAddress?.toMap());
  });

  test('order conversion rejects invalid status and timestamp fields', () {
    final data = orderToFirestore(
      CustomOrder(
        id: 'order-123',
        customerId: 'user-123',
        customerName: 'Customer',
        customerHandle: 'customer@example.com',
        source: OrderSource.app,
        productName: 'Studio Hoodie',
        silhouette: GarmentSilhouette.hoodie,
        size: 'M',
        quantity: 1,
        notes: '',
        status: OrderStatus.pending,
        createdAt: DateTime.utc(2026, 12, 11),
        deliveryDate: DateTime.utc(2026, 12, 16),
        cost: 45,
        profitPercent: 66.67,
      ),
    );
    data['status'] = 'unknown';
    expect(() => orderFromFirestore('order-123', data), throwsFormatException);
    data['status'] = 'pending';
    data['createdAt'] = DateTime.utc(2026, 12, 11);
    expect(() => orderFromFirestore('order-123', data), throwsFormatException);
  });

  test('order conversion rejects malformed delivery address data', () {
    final order = CustomOrder(
      id: 'order-123',
      customerId: 'user-123',
      customerName: 'Customer',
      customerHandle: 'customer@example.com',
      source: OrderSource.app,
      productName: 'Studio Hoodie',
      silhouette: GarmentSilhouette.hoodie,
      size: 'M',
      quantity: 1,
      notes: '',
      status: OrderStatus.pending,
      createdAt: DateTime.utc(2026, 12, 11),
      deliveryDate: DateTime.utc(2026, 12, 16),
      cost: 45,
      profitPercent: 66.67,
    );
    final data = orderToFirestore(order)
      ..['deliveryAddress'] = {'recipientName': 42};

    expect(() => orderFromFirestore(order.id, data), throwsFormatException);
  });
}
