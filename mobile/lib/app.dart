import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixora/core/constants/app_constants.dart';
import 'package:pixora/core/theme/app_theme.dart';
import 'package:pixora/features/settings/presentation/providers/settings_providers.dart';
import 'package:pixora/routing/app_router.dart';

/// Root widget for the Pixora application.
class PixoraApp extends ConsumerWidget {
  const PixoraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
