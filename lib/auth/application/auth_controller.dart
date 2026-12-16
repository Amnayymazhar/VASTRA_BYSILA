import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vastra_bysila/public/catalog/application/catalog_controller.dart';
import 'package:vastra_bysila/public/cart/application/cart_controller.dart';
import 'package:vastra_bysila/shared/models/delivery_address.dart';
import 'package:vastra_bysila/shared/models/user.dart';
import 'package:vastra_bysila/shared/providers/repository_providers.dart';

String authErrorMessage(Object error) {
  // Convert provider-specific failures into messages people can act on.
  if (error is FirebaseAuthException) {
    return switch (error.code) {
      'email-already-in-use' => 'An account already exists for this email.',
      'invalid-credential' || 'wrong-password' || 'user-not-found' =>
        'The email or password is incorrect.',
      'invalid-email' => 'Enter a valid email address.',
      'weak-password' => 'Choose a stronger password.',
      'too-many-requests' => 'Too many attempts. Try again later.',
      'user-disabled' => 'This account has been disabled.',
      'operation-not-allowed' =>
        'Email and password sign-in is not enabled in Firebase.',
      'network-request-failed' =>
        'Could not reach Firebase. Check your internet connection.',
      _ => error.message ?? 'Authentication failed. Please try again.',
    };
  }
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' =>
        'Firebase denied this request. Check the account role and security rules.',
      'unavailable' =>
        'Firebase is temporarily unavailable. Try again shortly.',
      _ => error.message ?? 'Firebase request failed. Please try again.',
    };
  }
  return 'Authentication failed: $error';
}

/// Keeps sign-in state in sync with Firebase and exposes account actions.
class AuthController extends AsyncNotifier<AppUser?> {
  @override
  Future<AppUser?> build() async {
    final repository = ref.read(authRepositoryProvider);
    final currentUser = await repository.getCurrentUser();
    // Listen for sign-in changes made outside this controller too.
    final subscription = repository.watchCurrentUser().listen(
      (user) => state = AsyncData(user),
      onError: (Object error, StackTrace stackTrace) {
        state = AsyncError(error, stackTrace);
      },
    );
    ref.onDispose(subscription.cancel);
    return currentUser;
  }

  Future<AppUser?> login({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      return ref
          .read(authRepositoryProvider)
          .login(email: email, password: password);
    });
    return state.valueOrNull;
  }

  Future<AppUser?> signup({
    required String name,
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      return ref
          .read(authRepositoryProvider)
          .signup(name: name, email: email, password: password);
    });
    return state.valueOrNull;
  }

  Future<AppUser> updateProfile({
    required String name,
    required String phone,
  }) async {
    if (state.valueOrNull == null) {
      throw StateError('A signed-in user is required to edit the profile.');
    }
    final user = await ref
        .read(authRepositoryProvider)
        .updateProfile(name: name, phone: phone);
    state = AsyncData(user);
    return user;
  }

  Future<AppUser> updateStorageProvider(StorageProvider storageProvider) async {
    final currentUser = state.valueOrNull;
    if (currentUser == null || !currentUser.isAdmin) {
      throw StateError('Only a signed-in admin can change storage settings.');
    }
    final user = await ref
        .read(authRepositoryProvider)
        .updateStorageProvider(storageProvider);
    state = AsyncData(user);
    return user;
  }

  Future<AppUser> saveDeliveryAddress(DeliveryAddress address) async {
    if (state.valueOrNull == null) {
      throw StateError('A signed-in user is required to save an address.');
    }
    final user = await ref
        .read(authRepositoryProvider)
        .saveDeliveryAddress(address);
    state = AsyncData(user);
    return user;
  }

  Future<void> resetPassword(String email) {
    return ref.read(authRepositoryProvider).resetPassword(email);
  }

  Future<void> logout() async {
    final currentUser = state.valueOrNull;
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).logout();
      state = const AsyncData(null);
      // Session-only shopping state must not carry over to another account.
      ref.read(cartProvider.notifier).clear();
      ref.read(favoritesProvider.notifier).clear();
    } catch (error, stackTrace) {
      state = AsyncData(currentUser);
      Error.throwWithStackTrace(error, stackTrace);
    }
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AppUser?>(AuthController.new);
