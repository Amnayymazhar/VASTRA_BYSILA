import 'package:vastra_bysila/shared/models/delivery_address.dart';
import 'package:vastra_bysila/shared/models/user.dart';

/// Authentication and profile operations required by the app.
abstract class AuthRepository {
  Stream<AppUser?> watchCurrentUser();
  Future<AppUser?> getCurrentUser();
  Future<AppUser> login({required String email, required String password});
  Future<AppUser> signup({
    required String name,
    required String email,
    required String password,
  });
  Future<AppUser> updateProfile({
    required String name,
    required String phone,
  });
  Future<AppUser> saveDeliveryAddress(DeliveryAddress address);
  Future<AppUser> updateStorageProvider(StorageProvider storageProvider);
  Future<void> resetPassword(String email);
  Future<void> logout();
}
