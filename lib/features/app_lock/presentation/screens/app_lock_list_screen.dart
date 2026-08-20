import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/layout/responsive_layout.dart';
import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glass_surface.dart';
import '../../../dpc/presentation/providers/dpc_provider.dart';
import '../providers/app_lock_provider.dart';

class AppLockListScreen extends ConsumerWidget {
  const AppLockListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (PlatformCapabilities.isIOS) {
      return const _ScreenTimeExplainerScreen();
    }
    if (!PlatformCapabilities.supportsAppEnumeration) {
      return const _UnsupportedPlatformScreen();
    }

    final appsAsync = ref.watch(appLockControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('App Lock')),
      body: CenteredContent(
        child: appsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
          error: (e, _) => Center(child: Text('Failed to load apps: $e')),
          data: (apps) => ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: apps.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final app = apps[i];
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(vertical: 4),
                leading: CircleAvatar(
                  backgroundColor: AppColors.surfaceElevated,
                  child: Icon(
                    app.isLocked ? Icons.lock : Icons.lock_open,
                    color: app.isLocked ? AppColors.primary : AppColors.textSecondary,
                    size: 20,
                  ),
                ),
                title: Text(app.displayName),
                subtitle: Text(app.packageName, style: const TextStyle(fontSize: 12)),
                trailing: Switch(
                  value: app.isLocked,
                  activeThumbColor: AppColors.primary,
                  onChanged: (v) =>
                      ref.read(appLockControllerProvider.notifier).toggleLock(app.packageName, v),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// iOS has no way to enumerate other apps or show a package-name-based lock
/// list — Apple's Screen Time API (FamilyControls) is the only real path,
/// and it requires OS-level authorization plus Apple's own opaque app
/// picker (no bundle IDs/names available to this app). This screen explains
/// that instead of silently showing an empty or misleading list.
class _ScreenTimeExplainerScreen extends ConsumerWidget {
  const _ScreenTimeExplainerScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dpcAsync = ref.watch(dpcControllerProvider);
    final authorized = dpcAsync.value?.isDeviceOwner ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('App Lock')),
      body: CenteredContent(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GlassSurface(
                gradientBorder: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      authorized ? Icons.verified_user_outlined : Icons.hourglass_bottom_outlined,
                      color: authorized ? AppColors.trusted : AppColors.caution,
                      size: 28,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      authorized ? 'Screen Time authorized' : 'Screen Time not authorized',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'iOS doesn\'t allow apps to see what\'s installed on your device or detect '
                      'which app is in the foreground — the mechanisms AppLockX uses on Android '
                      'aren\'t available here. App blocking on iOS is only possible through '
                      'Apple\'s Screen Time API: you pick apps in Apple\'s own picker (AppLockX '
                      'never sees their names), and iOS itself enforces the block.',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.5),
                    ),
                    const SizedBox(height: 16),
                    if (!authorized)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () =>
                              ref.read(dpcControllerProvider.notifier).requestProvisioning(),
                          child: const Text('Authorize Screen Time'),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const GlassSurface(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.construction_outlined, color: AppColors.textSecondary, size: 18),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'The app-selection picker and shield enforcement aren\'t wired up in '
                        'this build yet — they require embedding Apple\'s SwiftUI '
                        'FamilyActivityPicker and a granted family-controls entitlement.',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown on platforms where per-app locking is not supported
/// (web, Linux, Windows, macOS).
class _UnsupportedPlatformScreen extends StatelessWidget {
  const _UnsupportedPlatformScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('App Lock')),
      body: CenteredContent(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: GlassSurface(
            gradientBorder: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.desktop_windows_outlined,
                    color: AppColors.accent, size: 28),
                const SizedBox(height: 12),
                Text('Not available on this platform',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                const Text(
                  'Per-app locking requires Android\'s AccessibilityService '
                  'or iOS\'s Screen Time API (FamilyControls). On desktop and '
                  'web platforms, AppLockX provides core security features '
                  '(PIN, biometrics, session management, policy engine, '
                  'activity logging, file protection) but cannot control '
                  'which applications are locked.',
                  style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.5),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
