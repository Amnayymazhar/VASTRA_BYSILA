import 'dart:typed_data';

import 'package:vastra_bysila/shared/models/user.dart';
import 'package:vastra_bysila/shared/repositories/storage_repository.dart';

class PreferredStorageRepository implements StorageRepository {
  const PreferredStorageRepository({
    required this.preferred,
    required this.firebase,
    required this.supabase,
  });

  final StorageProvider preferred;
  final StorageRepository firebase;
  final StorageRepository? supabase;

  StorageRepository get _preferred => switch (preferred) {
    StorageProvider.firebase => firebase,
    StorageProvider.supabase => _supabase,
  };

  StorageRepository get _supabase =>
      supabase ??
      (throw StateError(
        'Supabase Storage is selected but not configured. '
        'Provide SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY.',
      ));

  StorageRepository _forPath(String path) =>
      path.startsWith('supabase:') ? _supabase : firebase;

  @override
  Future<String> uploadProductImage({
    required String userId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) => _preferred.uploadProductImage(
    userId: userId,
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
  }) => _preferred.uploadOrderReference(
    userId: userId,
    bytes: bytes,
    fileName: fileName,
    contentType: contentType,
  );

  @override
  Future<void> deleteOrderReference({
    required String userId,
    required String storagePath,
  }) => _forPath(storagePath).deleteOrderReference(
    userId: userId,
    storagePath: storagePath,
  );

  @override
  Future<void> deleteProductImage({required String storagePath}) =>
      _forPath(storagePath).deleteProductImage(storagePath: storagePath);

  @override
  Future<Uint8List> getImageBytes(String storagePath) =>
      _forPath(storagePath).getImageBytes(storagePath);
}
