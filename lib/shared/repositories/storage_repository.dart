import 'dart:typed_data';

/// Upload, remove, and read image files without exposing Storage SDK details.
abstract class StorageRepository {
  Future<String> uploadProductImage({
    required String userId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  });

  Future<String> uploadOrderReference({
    required String userId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  });

  Future<void> deleteOrderReference({
    required String userId,
    required String storagePath,
  });

  Future<void> deleteProductImage({required String storagePath});

  Future<Uint8List> getImageBytes(String storagePath);
}
