import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/permissions/permission_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/platform/database_init.dart' as platform;

void main() {
  platform.initPlatformDatabase();
  runApp(const ProviderScope(child: AppLockXApp()));
}

class AppLockXApp extends ConsumerStatefulWidget {
  const AppLockXApp({super.key});

  @override
  ConsumerState<AppLockXApp> createState() => _AppLockXAppState();
}

class _AppLockXAppState extends ConsumerState<AppLockXApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Refresh permission status when the user returns from system settings.
      ref.read(permissionControllerProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'AppLockX',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: router,
    );
  }
}
