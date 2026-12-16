import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vastra_bysila/firebase/storage/preferred_storage_repository.dart';
import 'package:vastra_bysila/shared/models/user.dart';
import 'package:vastra_bysila/shared/repositories/storage_repository.dart';

void main() {
  test('uploads use the saved provider preference', () async {
    final firebase = _FakeStorageRepository();
    final supabase = _FakeStorageRepository();
    final repository = PreferredStorageRepository(
      preferred: StorageProvider.supabase,
      firebase: firebase,
      supabase: supabase,
    );

    await repository.uploadProductImage(
      userId: 'admin-1',
      bytes: Uint8List.fromList([1, 2, 3]),
      fileName: 'image.png',
    );

    expect(supabase.uploadedProductImage, isTrue);
    expect(firebase.uploadedProductImage, isFalse);
  });

  test('tagged Supabase paths continue to use Supabase after a switch', () async {
    final firebase = _FakeStorageRepository();
    final supabase = _FakeStorageRepository();
    final repository = PreferredStorageRepository(
      preferred: StorageProvider.firebase,
      firebase: firebase,
      supabase: supabase,
    );

    await repository.getImageBytes('supabase:product-images/admin-1/front.png');

    expect(supabase.readPath, 'supabase:product-images/admin-1/front.png');
    expect(firebase.readPath, isNull);
  });

  test('selecting unconfigured Supabase fails with setup guidance', () async {
    final repository = PreferredStorageRepository(
      preferred: StorageProvider.supabase,
      firebase: _FakeStorageRepository(),
      supabase: null,
    );

    expect(
      () => repository.uploadProductImage(
        userId: 'admin-1',
        bytes: Uint8List.fromList([1, 2, 3]),
        fileName: 'image.png',
      ),
      throwsA(isA<StateError>()),
    );
  });
}

class _FakeStorageRepository implements StorageRepository {
  bool uploadedProductImage = false;
  String? readPath;

  @override
  Future<String> uploadProductImage({
    required String userId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async {
    uploadedProductImage = true;
    return 'test:$fileName';
  }

  @override
  Future<String> uploadOrderReference({
    required String userId,
    required Uint8List bytes,
    required String fileName,
    String? contentType,
  }) async => 'test:$fileName';

  @override
  Future<void> deleteOrderReference({
    required String userId,
    required String storagePath,
  }) async {}

  @override
  Future<void> deleteProductImage({required String storagePath}) async {}

  @override
  Future<Uint8List> getImageBytes(String storagePath) async {
    readPath = storagePath;
    return Uint8List(0);
  }
}
