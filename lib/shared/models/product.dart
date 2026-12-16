/// The simple garment shape used for image fallbacks and order details.
enum GarmentSilhouette {
  tee,
  hoodie,
  jacket,
  tote,
  shirt,
  cap,
}

/// Product data shared by the buyer catalog, cart, and admin tools.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.audience,
    required this.description,
    required this.basePrice,
    required this.silhouette,
    required this.availableSizes,
    required this.leadTimeDays,
    this.imageAsset = '',
    this.galleryAssets = const [],
    this.badge,
    this.rating = 0,
    this.reviewCount = 0,
    this.compareAtPrice,
    this.createdAt,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String category;
  final String audience;
  final String description;
  final double basePrice;
  final GarmentSilhouette silhouette;
  final List<String> availableSizes;
  final int leadTimeDays;
  final String imageAsset;
  final List<String> galleryAssets;
  final String? badge;
  final double rating;
  final int reviewCount;
  final double? compareAtPrice;
  final DateTime? createdAt;
  final bool isActive;

  /// Uses the gallery when present, otherwise falls back to the main image.
  List<String> get effectiveGallery => galleryAssets.isNotEmpty
      ? galleryAssets
      : (imageAsset.isNotEmpty ? [imageAsset] : const []);

  Product copyWith({
    String? id,
    String? name,
    String? category,
    String? audience,
    String? description,
    double? basePrice,
    GarmentSilhouette? silhouette,
    List<String>? availableSizes,
    int? leadTimeDays,
    String? imageAsset,
    List<String>? galleryAssets,
    String? badge,
    double? rating,
    int? reviewCount,
    double? compareAtPrice,
    DateTime? createdAt,
    bool? isActive,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      audience: audience ?? this.audience,
      description: description ?? this.description,
      basePrice: basePrice ?? this.basePrice,
      silhouette: silhouette ?? this.silhouette,
      availableSizes: availableSizes ?? this.availableSizes,
      leadTimeDays: leadTimeDays ?? this.leadTimeDays,
      imageAsset: imageAsset ?? this.imageAsset,
      galleryAssets: galleryAssets ?? this.galleryAssets,
      badge: badge ?? this.badge,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      compareAtPrice: compareAtPrice ?? this.compareAtPrice,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
    );
  }
}

int compareNewestProducts(Product first, Product second) {
  final firstCreatedAt = first.createdAt;
  final secondCreatedAt = second.createdAt;
  if (firstCreatedAt != null && secondCreatedAt != null) {
    final byCreationDate = secondCreatedAt.compareTo(firstCreatedAt);
    if (byCreationDate != 0) return byCreationDate;
  } else if (firstCreatedAt != null) {
    return -1;
  } else if (secondCreatedAt != null) {
    return 1;
  }
  return first.name.compareTo(second.name);
}
