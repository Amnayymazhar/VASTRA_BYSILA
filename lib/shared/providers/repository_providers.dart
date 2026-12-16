import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vastra_bysila/auth/application/auth_controller.dart';
import 'package:vastra_bysila/core/config/app_config.dart';
import 'package:vastra_bysila/firebase/auth/firebase_auth_repository.dart';
import 'package:vastra_bysila/firebase/firestore/firebase_order_repository.dart';
import 'package:vastra_bysila/firebase/firestore/firebase_product_repository.dart';
import 'package:vastra_bysila/firebase/storage/firebase_storage_repository.dart';
import 'package:vastra_bysila/firebase/storage/preferred_storage_repository.dart';
import 'package:vastra_bysila/firebase/storage/supabase_storage_repository.dart';
import 'package:vastra_bysila/shared/models/user.dart';
import 'package:vastra_bysila/shared/repositories/auth_repository.dart';
import 'package:vastra_bysila/shared/repositories/order_repository.dart';
import 'package:vastra_bysila/shared/repositories/product_repository.dart';
import 'package:vastra_bysila/shared/repositories/storage_repository.dart';

// Keep Firebase access behind repository interfaces so screens stay backend-agnostic.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(),
);

final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => FirebaseProductRepository(),
);

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => FirebaseOrderRepository(),
);

final storageRepositoryProvider = Provider<StorageRepository>((ref) {
  final preference =
      ref.watch(authControllerProvider).valueOrNull?.storageProvider ??
      StorageProvider.firebase;
  return PreferredStorageRepository(
    preferred: preference,
    firebase: FirebaseStorageRepository(),
    supabase: AppConfig.hasSupabaseConfig
        ? SupabaseStorageRepository(client: Supabase.instance.client)
        : null,
  );
});
