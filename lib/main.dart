import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vastra_bysila/app.dart';
import 'package:vastra_bysila/core/config/app_config.dart';
import 'package:vastra_bysila/firebase_options.dart';

/// Starts Flutter, connects to the configured Firebase project, then opens the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
 if (AppConfig.supabaseUrl.isNotEmpty && AppConfig.supabasePublishableKey.isNotEmpty) {
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabasePublishableKey,
      accessToken: () async =>
          firebase_auth.FirebaseAuth.instance.currentUser?.getIdToken(),
    );
  } else if (AppConfig.supabaseUrl.isNotEmpty ||
      AppConfig.supabasePublishableKey.isNotEmpty) {
    throw StateError(
      'Set both SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY to enable Supabase.',
    );
  }
  // Riverpod's scope makes shared app state available to every screen.
  runApp(const ProviderScope(child: VastraApp()));
}
