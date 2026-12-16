import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:vastra_bysila/shared/models/delivery_address.dart';
import 'package:vastra_bysila/shared/models/user.dart';
import 'package:vastra_bysila/shared/repositories/auth_repository.dart';

/// Connects Firebase Authentication to the app's Firestore user profiles.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    firebase_auth.FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? firebase_auth.FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final firebase_auth.FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  @override
  Stream<AppUser?> watchCurrentUser() => _auth.authStateChanges().asyncMap(
    (user) => user == null ? null : _loadProfile(user),
  );

  @override
  Future<AppUser?> getCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return _loadProfile(user);
  }

  @override
  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase Authentication returned no signed-in user.');
    }
    return _loadProfile(user);
  }

  @override
  Future<AppUser> signup({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Firebase Authentication returned no created user.');
    }

    await user.updateDisplayName(name.trim());
    return _loadProfile(user);
  }

  @override
  Future<AppUser> updateProfile({
    required String name,
    required String phone,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('A signed-in user is required to edit the profile.');
    }
    final trimmedName = name.trim();
    final trimmedPhone = phone.trim();
    if (trimmedName.isEmpty || trimmedName.length > 100) {
      throw ArgumentError.value(name, 'name', 'must be 1 to 100 characters');
    }
    if (trimmedPhone.length > 32) {
      throw ArgumentError.value(phone, 'phone', 'must be at most 32 characters');
    }

    await _users.doc(user.uid).update({
      'name': trimmedName,
      'phone': trimmedPhone,
    });
    await user.updateDisplayName(trimmedName);
    return _loadProfile(user);
  }

  @override
  Future<AppUser> saveDeliveryAddress(DeliveryAddress address) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('A signed-in user is required to save an address.');
    }

    for (final entry in address.toMap().entries) {
      final error = DeliveryAddress.validationErrorFor(entry.key, entry.value);
      if (error != null) {
        throw ArgumentError.value(entry.value, entry.key, error);
      }
    }

    await _users.doc(user.uid).update({
      'savedDeliveryAddress': address.toMap(),
    });
    return _loadProfile(user);
  }

  @override
  Future<AppUser> updateStorageProvider(StorageProvider storageProvider) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('A signed-in user is required to change storage.');
    }

    await _users.doc(user.uid).update({
      'preferences.storageProvider': storageProvider.name,
    });
    return _loadProfile(user);
  }

  @override
  Future<void> resetPassword(String email) async {
    final normalizedEmail = email.trim();
    if (normalizedEmail.isEmpty) {
      throw ArgumentError.value(email, 'email', 'must not be empty');
    }
    await _auth.sendPasswordResetEmail(email: normalizedEmail);
  }

  Future<AppUser> _loadProfile(firebase_auth.User user) async {
    final document = _users.doc(user.uid);
    var snapshot = await document.get();

    // New accounts start as buyers; admin access must be assigned separately.
    if (!snapshot.exists) {
      final email = user.email;
      if (email == null || email.isEmpty) {
        throw StateError('The signed-in account does not have an email.');
      }
      final profile = <String, dynamic>{
        'uid': user.uid,
        'name': user.displayName ?? email.split('@').first,
        'email': email,
        'role': 'buyer',
        'phone': '',
        'preferences': {'storageProvider': StorageProvider.firebase.name},
      };
      await document.set(profile);
      snapshot = await document.get();
    }

    final data = snapshot.data();
    if (data == null) {
      throw StateError('The account profile could not be loaded.');
    }
    if (data['uid'] != user.uid ||
        data['name'] is! String ||
        data['email'] is! String ||
        data['phone'] is! String ||
        (data['preferences'] != null && data['preferences'] is! Map) ||
        (data['savedDeliveryAddress'] != null &&
            data['savedDeliveryAddress'] is! Map)) {
      throw const FormatException('The account profile has invalid fields.');
    }

    final preferences = data['preferences'] as Map<String, dynamic>?;
    final addressData = data['savedDeliveryAddress'] as Map<String, dynamic>?;
    final storageProvider = switch (preferences?['storageProvider']) {
      null || 'firebase' => StorageProvider.firebase,
      'supabase' => StorageProvider.supabase,
      _ => throw const FormatException(
        'The account storage preference is invalid.',
      ),
    };

    final role = switch (data['role']) {
      'buyer' => UserRole.buyer,
      'admin' => UserRole.admin,
      _ => throw const FormatException('The account role is invalid.'),
    };

    return AppUser(
      id: user.uid,
      name: data['name'] as String,
      email: data['email'] as String,
      phone: data['phone'] as String,
      role: role,
      storageProvider: storageProvider,
      savedDeliveryAddress: addressData == null
          ? null
          : DeliveryAddress.fromMap(addressData),
    );
  }

  @override
  Future<void> logout() => _auth.signOut();
}
