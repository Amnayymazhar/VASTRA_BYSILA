import 'package:vastra_bysila/shared/models/delivery_address.dart';

/// App-level roles used to choose the buyer or admin experience.
enum UserRole { buyer, admin }

enum StorageProvider { firebase, supabase }

/// The signed-in person's profile as used by the app.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone = '',
    this.storageProvider = StorageProvider.firebase,
    this.savedDeliveryAddress,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String phone;
  final StorageProvider storageProvider;
  final DeliveryAddress? savedDeliveryAddress;

  bool get isAdmin => role == UserRole.admin;

  AppUser copyWith({
    String? id,
    String? name,
    String? email,
    UserRole? role,
    String? phone,
    StorageProvider? storageProvider,
    DeliveryAddress? savedDeliveryAddress,
  }) {
    return AppUser(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      storageProvider: storageProvider ?? this.storageProvider,
      savedDeliveryAddress: savedDeliveryAddress ?? this.savedDeliveryAddress,
    );
  }
}
