import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/layout/responsive_layout.dart';
import '../../../../core/permissions/permission_provider.dart';
import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/device_policy_state.dart';
import '../providers/dpc_provider.dart';

class DpcScreen extends ConsumerWidget {
  const DpcScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stateAsync = ref.watch(dpcControllerProvider);
    final permsAsync = ref.watch(permissionControllerProvider);
    final perms = permsAsync.valueOrNull;
    final isIOS = PlatformCapabilities.isIOS;

    return Scaffold(
      appBar: AppBar(
        title: Text(isIOS ? 'Screen Time' : 'Device Policy Controller'),
      ),
      body: CenteredContent(
        child: stateAsync.when(
          loading: () => const Center(
              child:
                  CircularProgressIndicator(color: AppColors.primary)),
          error: (e, _) =>
              Center(child: Text('Failed to load status: $e')),
          data: (DevicePolicyState dpc) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Icon(
                        dpc.isDeviceOwner
                            ? Icons.verified_user
                            : Icons.gpp_maybe_outlined,
                        color: dpc.isDeviceOwner
                            ? AppColors.trusted
                            : AppColors.caution,
                        size: 32,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              isIOS
                                  ? (dpc.isDeviceOwner
                                      ? 'Screen Time authorized'
                                      : 'Not authorized')
                                  : (dpc.isDeviceOwner
                                      ? 'Device Owner mode active'
                                      : 'Not provisioned'),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isIOS
                                  ? (dpc.isDeviceOwner
                                      ? 'AppLockX can request Screen Time restrictions via Apple\'s ManagedSettings framework.'
                                      : 'Grant Screen Time authorization to enable app-blocking features on iOS.')
                                  : (dpc.isDeviceOwner
                                      ? 'AppLockX has elevated Android Enterprise device control.'
                                      : 'Enroll via ADB or QR-based enterprise onboarding to unlock uninstall protection and app restriction enforcement.'),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (!dpc.isDeviceOwner)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => ref
                        .read(dpcControllerProvider.notifier)
                        .requestProvisioning(),
                    icon: Icon(
                        isIOS ? Icons.shield_outlined : Icons.qr_code),
                    label: Text(isIOS
                        ? 'Authorize Screen Time'
                        : 'Start Provisioning'),
                  ),
                ),
              const SizedBox(height: 8),
              if (!isIOS) ...[
                Card(
                  child: SwitchListTile(
                    title: const Text('Uninstall Protection'),
                    subtitle: const Text(
                        'Requires device admin/owner mode'),
                    value: dpc.uninstallProtectionEnabled,
                    activeThumbColor: AppColors.primary,
                    onChanged: dpc.isDeviceOwner
                        ? (v) => ref
                            .read(dpcControllerProvider.notifier)
                            .toggleUninstallProtection(v)
                        : null,
                  ),
                ),
                const SizedBox(height: 8),

                // ── Accessibility service status ──────────────────────
                if (PlatformCapabilities
                    .hasAccessibilitySettings) ...[
                  Card(
                    child: ListTile(
                      leading: Icon(
                        perms?[AppPermission.accessibilityService] == PermissionGrantState.granted
                            ? Icons.accessibility_new
                            : Icons.accessibility_new_outlined,
                        color:
                            perms?[AppPermission.accessibilityService] == PermissionGrantState.granted
                                ? AppColors.trusted
                                : AppColors.caution,
                      ),
                      title: const Text('Accessibility Service'),
                      subtitle: Text(
                        perms?[AppPermission.accessibilityService] == PermissionGrantState.granted
                            ? 'Active — locked apps are detected'
                            : 'Required for foreground app detection',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing:
                          perms?[AppPermission.accessibilityService] == PermissionGrantState.granted
                              ? const Icon(Icons.check_circle,
                                  color: AppColors.trusted, size: 20)
                              : TextButton(
                                  onPressed: () => ref
                                      .read(
                                          permissionControllerProvider
                                              .notifier)
                                      .request(AppPermission.accessibilityService),
                                  child: const Text('Enable'),
                                ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],

                // ── Notification listener status ──────────────────────
                if (PlatformCapabilities
                    .hasNotificationListenerSettings) ...[
                  Card(
                    child: ListTile(
                      leading: Icon(
                        perms?[AppPermission.notificationListener] == PermissionGrantState.granted
                            ? Icons.notifications
                            : Icons.notifications_off_outlined,
                        color:
                            perms?[AppPermission.notificationListener] == PermissionGrantState.granted
                                ? AppColors.trusted
                                : AppColors.caution,
                      ),
                      title: const Text('Notification Listener'),
                      subtitle: Text(
                        perms?[AppPermission.notificationListener] == PermissionGrantState.granted
                            ? 'Active — notifications are masked'
                            : 'Required for notification masking',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing:
                          perms?[AppPermission.notificationListener] == PermissionGrantState.granted
                              ? const Icon(Icons.check_circle,
                                  color: AppColors.trusted, size: 20)
                              : TextButton(
                                  onPressed: () => ref
                                      .read(
                                          permissionControllerProvider
                                              .notifier)
                                      .request(AppPermission.notificationListener),
                                  child: const Text('Enable'),
                                ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],

                // ── System limitations ────────────────────────────────
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text('System limitations',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium),
                        const SizedBox(height: 8),
                        const Text(
                          'AppLockX cannot prevent factory reset via recovery mode, cannot block '
                          'bootloader flashing, and cannot override firmware-level modifications. '
                          'Post-reset identity recovery re-establishes policies upon re-authentication.',
                          style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text('Platform limitations',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium),
                        const SizedBox(height: 8),
                        const Text(
                          'iOS has no uninstall-blocking API and no enterprise device-ownership '
                          'concept for a regular App Store app — that requires actual MDM '
                          'enrollment via Apple Business Manager, outside this app entirely. '
                          'Screen Time authorization is the closest available capability, and '
                          'only covers app-blocking, not uninstall prevention.',
                          style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
