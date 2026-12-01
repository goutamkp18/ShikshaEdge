import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shiksha_edge/core/config/app_config.dart';
import 'package:shiksha_edge/core/routing/app_router.dart';
import 'package:shiksha_edge/core/theme/app_theme.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';

class ShikshaEdgeApp extends ConsumerStatefulWidget {
  const ShikshaEdgeApp({super.key});

  @override
  ConsumerState<ShikshaEdgeApp> createState() => _ShikshaEdgeAppState();
}

class _ShikshaEdgeAppState extends ConsumerState<ShikshaEdgeApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(authControllerProvider.notifier).restoreSessionOnStartup(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}
