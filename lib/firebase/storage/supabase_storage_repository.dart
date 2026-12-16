import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vastra_bysila/shared/repositories/storage_repository.dart';

class SupabaseStorageRepository implements StorageRepository {
  SupabaseStorageRepository({required SupabaseClient client})
    : _client = client;

  static const int _maxUploadBytes = 10 * 1024 * 1024;
  static const Set<String> _supportedContentTypes = {
    'image/jpeg',
    'image/png',
    'image/webp',
    'image/gif',
    'image/heic',
    'image/heif',
  };

  final SupabaseClient _client;

  @override
  Future<String> uploadProductImage({
    required String userId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) => _upload(
    userId: userId,
    folder: 'product-images',
    bytes: bytes,
    fileName: fileName,
    contentType: contentType,
  );

  @override
  Future<String> uploadOrderReference({
    required String userId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) => _upload(
    userId: userId,
    folder: 'order-references',
    bytes: bytes,
    fileName: fileName,
    contentType: contentType,
  );

  Future<String> _upload({
    required String userId,
    required String folder,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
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
    final path = '$userId/$uploadName';
    await _client.storage.from(folder).uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: resolvedContentType),
    );
    return 'supabase:$folder/$path';
  }

  @override
  Future<void> deleteOrderReference({
    required String userId,
    required String storagePath,
  }) async {
    final prefix = 'supabase:order-references/$userId/';
    if (!storagePath.startsWith(prefix) ||
        storagePath.substring(prefix.length).contains('/')) {
      throw ArgumentError.value(
        storagePath,
        'storagePath',
        'must be a Supabase order reference owned by this user',
      );
    }
    await _client.storage
        .from('order-references')
        .remove([storagePath.substring('supabase:order-references/'.length)]);
  }

  @override
  Future<void> deleteProductImage({required String storagePath}) async {
    final path = storagePath.startsWith('supabase:')
        ? storagePath.substring('supabase:'.length)
        : storagePath;
    final segments = path.split('/');
    if (segments.length != 3 || segments.first != 'product-images') {
      throw ArgumentError.value(
        storagePath,
        'storagePath',
        'must be a Supabase product image path',
      );
    }
    await _client.storage.from('product-images').remove([
      segments.skip(1).join('/'),
    ]);
  }

  @override
  Future<Uint8List> getImageBytes(String storagePath) async {
    final path = storagePath.startsWith('supabase:')
        ? storagePath.substring('supabase:'.length)
        : storagePath;
    final segments = path.split('/');
    if (segments.length != 3 ||
        !{'product-images', 'order-references'}.contains(segments.first)) {
      throw ArgumentError.value(
        storagePath,
        'storagePath',
        'must be a supported Supabase image path',
      );
    }
    final bytes = await _client.storage
        .from(segments.first)
        .download(segments.skip(1).join('/'));
    if (bytes.isEmpty) {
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
