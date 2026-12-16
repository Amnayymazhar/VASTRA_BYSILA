import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:vastra_bysila/shared/repositories/storage_repository.dart';

/// Handles image uploads and reads while keeping Storage paths in app data.
class FirebaseStorageRepository implements StorageRepository {
  FirebaseStorageRepository({FirebaseStorage? storage})
    : _storage = storage ?? FirebaseStorage.instance;

  static const int _maxUploadBytes = 10 * 1024 * 1024;
  static const Set<String> _supportedContentTypes = {
    'image/jpeg',
    'image/png',
    'image/webp',
    'image/gif',
    'image/heic',
    'image/heif',
  };
  final FirebaseStorage _storage;

  @override
  Future<String> uploadProductImage({
    required String userId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
    final path = await _upload(
      userId: userId,
      folder: 'product-images',
      bytes: bytes,
      fileName: fileName,
      contentType: contentType,
    );
    return path;
  }

  @override
  Future<String> uploadOrderReference({
    required String userId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
    return _upload(
      userId: userId,
      folder: 'order-references',
      bytes: bytes,
      fileName: fileName,
      contentType: contentType,
    );
  }

  Future<String> _upload({
    required String userId,
    required String folder,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
    // Validate the path owner and image before starting a Storage upload.
    if (userId.isEmpty || userId.contains('/')) {
      throw ArgumentError.value(userId, 'userId', 'must be a valid UID');
    }

    final resolvedContentType = contentType ?? _contentType(fileName);
    if (!_supportedContentTypes.contains(resolvedContentType)) {
      throw FormatException(
        'Unsupported reference image type: $resolvedContentType',
      );
    }
    if (bytes.isEmpty || bytes.lengthInBytes > _maxUploadBytes) {
      throw const FormatException(
        'Image must be larger than 0 and at most 10 MB.',
      );
    }

    final extension = _extensionFor(resolvedContentType);
    final uploadName = '${DateTime.now().microsecondsSinceEpoch}.$extension';
    final reference = _storage.ref().child('$folder/$userId/$uploadName');
    await reference.putData(
      bytes,
      SettableMetadata(contentType: resolvedContentType),
    );
    // Store this object path in Firestore; the UI resolves it through Storage.
    return reference.fullPath;
  }

  @override
  Future<void> deleteOrderReference({
    required String userId,
    required String storagePath,
  }) async {
    final prefix = 'order-references/$userId/';
    if (!storagePath.startsWith(prefix) ||
        storagePath.substring(prefix.length).contains('/')) {
      throw ArgumentError.value(
        storagePath,
        'storagePath',
        'must be an order reference owned by this user',
      );
    }
    await _storage.ref(storagePath).delete();
  }

  @override
  Future<void> deleteProductImage({required String storagePath}) async {
    final segments = storagePath.split('/');
    if (segments.length != 3 || segments.first != 'product-images') {
      throw ArgumentError.value(
        storagePath,
        'storagePath',
        'must be a product image path',
      );
    }
    await _storage.ref(storagePath).delete();
  }

  @override
  Future<Uint8List> getImageBytes(String storagePath) async {
    if (!storagePath.startsWith('product-images/') &&
        !storagePath.startsWith('order-references/')) {
      throw ArgumentError.value(
        storagePath,
        'storagePath',
        'must be a supported image path',
      );
    }
    final bytes = await _storage.ref(storagePath).getData(_maxUploadBytes);
    if (bytes == null || bytes.isEmpty) {
      throw StateError('The requested image is empty or unavailable.');
    }
    return bytes;
  }

  String _contentType(String fileName) {
    final dot = fileName.lastIndexOf('.');
    final extension =
        dot == -1 ? '' : fileName.substring(dot + 1).toLowerCase();
    return switch (extension) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      'gif' => 'image/gif',
      'heic' => 'image/heic',
      'heif' => 'image/heif',
      _ => 'application/octet-stream',
    };
  }

  String _extensionFor(String contentType) => switch (contentType) {
    'image/jpeg' => 'jpg',
    'image/png' => 'png',
    'image/webp' => 'webp',
    'image/gif' => 'gif',
    'image/heic' => 'heic',
    'image/heif' => 'heif',
    _ => 'img',
  };
}
