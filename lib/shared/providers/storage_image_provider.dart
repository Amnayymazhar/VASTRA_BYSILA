import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vastra_bysila/shared/providers/repository_providers.dart';

/// Loads image bytes from Storage and caches the request by its object path.
final storageImageBytesProvider =
    FutureProvider.family<Uint8List, String>((ref, storagePath) {
      return ref.read(storageRepositoryProvider).getImageBytes(storagePath);
    });
