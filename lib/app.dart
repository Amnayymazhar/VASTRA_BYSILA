import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vastra_bysila/core/config/app_config.dart';
import 'package:vastra_bysila/core/router/app_router.dart';
import 'package:vastra_bysila/core/theme/app_theme.dart';

/// Sets up the app-wide theme and navigation configuration.
class VastraApp extends ConsumerWidget {
  const VastraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep the router in Riverpod so screens can share and refresh navigation state.
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: router,
    );
  }
}
