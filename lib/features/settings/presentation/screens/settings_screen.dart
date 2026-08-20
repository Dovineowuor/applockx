import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/layout/responsive_layout.dart';
import '../../../../core/permissions/permission_provider.dart';
import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authStateProvider);
    final authState = authAsync.value;
    final permsAsync = ref.watch(permissionControllerProvider);
    final perms = permsAsync.valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: CenteredContent(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _SectionHeader('Authentication'),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Biometric unlock'),
                    subtitle: Text(
                      PlatformCapabilities.supportsBiometrics
                          ? 'Fast verification via BiometricPrompt'
                          : 'Not available on this platform',
                    ),
                    value: authState?.biometricEnabled ?? false,
                    activeThumbColor: AppColors.primary,
                    onChanged: PlatformCapabilities.supportsBiometrics
                        ? (v) => ref
                            .read(authStateProvider.notifier)
                            .toggleBiometric(v)
                        : null,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Passkey fallback'),
                    subtitle: const Text(
                        'Device-bound secure authentication'),
                    value: authState?.passkeyEnabled ?? false,
                    activeThumbColor: AppColors.primary,
                    onChanged: (v) => ref
                        .read(authStateProvider.notifier)
                        .togglePasskey(v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const _SectionHeader('Privacy & Protection'),
            Card(
              child: Column(
                children: [
                  _NavTile(
                    icon: Icons.notifications_off_outlined,
                    title: 'Notification Privacy',
                    subtitle: 'Mask sensitive content on locked apps',
                    onTap: () =>
                        context.go('/settings/notification-privacy'),
                  ),
                  const Divider(height: 1),
                  _NavTile(
                    icon: Icons.folder_special_outlined,
                    title: 'File Protection',
                    subtitle: 'Encrypted vault for sensitive files',
                    onTap: () =>
                        context.go('/settings/file-protection'),
                  ),
                  const Divider(height: 1),
                  _NavTile(
                    icon: Icons.description_outlined,
                    title: 'Activity Logging',
                    subtitle: 'Audit trail of security events',
                    onTap: () =>
                        context.go('/settings/activity-log'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const _SectionHeader('Backup & Recovery'),
            Card(
              child: _NavTile(
                icon: Icons.restore_outlined,
                title: 'Backup & Recovery',
                subtitle:
                    'Policy snapshots and cold-start recovery',
                onTap: () =>
                    context.go('/settings/backup-recovery'),
              ),
            ),

            // ── Platform Permissions (all platforms) ─────────────────
            if (PlatformCapabilities.isAndroid ||
                PlatformCapabilities.isIOS ||
                PlatformCapabilities.isMacOS ||
                PlatformCapabilities.isWindows ||
                PlatformCapabilities.isLinux ||
                kIsWeb) ...[
              const SizedBox(height: 20),
              const _SectionHeader('Platform Permissions'),
              Card(
                child: Column(
                  children: [
                    // Android permissions
                    if (PlatformCapabilities.isAndroid) ...[
                      _PermissionTile(
                        icon: Icons.accessibility_new_outlined,
                        title: 'Accessibility Service',
                        description:
                            'Detects locked apps in the foreground',
                        granted:
                            perms?[AppPermission.accessibilityService] == PermissionGrantState.granted,
                        onOpen: () => ref
                            .read(permissionControllerProvider.notifier)
                            .request(AppPermission.accessibilityService),
                      ),
                      const Divider(height: 1),
                      _PermissionTile(
                        icon: Icons.notifications_off_outlined,
                        title: 'Notification Listener',
                        description:
                            'Masks sensitive notification content',
                        granted:
                            perms?[AppPermission.notificationListener] == PermissionGrantState.granted,
                        onOpen: () => ref
                            .read(permissionControllerProvider.notifier)
                            .request(AppPermission.notificationListener),
                      ),
                      const Divider(height: 1),
                      _PermissionTile(
                        icon: Icons.admin_panel_settings_outlined,
                        title: 'Device Admin',
                        description:
                            'Uninstall protection and app suspension',
                        granted: perms?[AppPermission.deviceAdmin] == PermissionGrantState.granted,
                        onOpen: () => ref
                            .read(permissionControllerProvider.notifier)
                            .request(AppPermission.deviceAdmin),
                      ),
                      const Divider(height: 1),
                      _PermissionTile(
                        icon: Icons.timeline_outlined,
                        title: 'Usage Stats',
                        description:
                            'App usage analytics and idle detection',
                        granted: perms?[AppPermission.usageStats] == PermissionGrantState.granted,
                        onOpen: () => ref
                            .read(permissionControllerProvider.notifier)
                            .request(AppPermission.usageStats),
                      ),
                    ],

                    // iOS permissions
                    if (PlatformCapabilities.isIOS) ...[
                      _PermissionTile(
                        icon: Icons.fingerprint,
                        title: 'Face ID / Touch ID',
                        description:
                            'Quick biometric unlock',
                        granted: perms?[AppPermission.faceId] == PermissionGrantState.granted,
                        onOpen: () => ref
                            .read(permissionControllerProvider.notifier)
                            .request(AppPermission.faceId),
                      ),
                      const Divider(height: 1),
                      _PermissionTile(
                        icon: Icons.notifications_outlined,
                        title: 'Notifications',
                        description:
                            'Security alerts and masked indicators',
                        granted: perms?[AppPermission.iosNotifications] == PermissionGrantState.granted,
                        onOpen: () => ref
                            .read(permissionControllerProvider.notifier)
                            .request(AppPermission.iosNotifications),
                      ),
                      const Divider(height: 1),
                      _PermissionTile(
                        icon: Icons.photo_library_outlined,
                        title: 'Photo Library',
                        description:
                            'Protect sensitive photos',
                        granted: perms?[AppPermission.photoLibrary] == PermissionGrantState.granted,
                        onOpen: () => ref
                            .read(permissionControllerProvider.notifier)
                            .request(AppPermission.photoLibrary),
                      ),
                    ],

                    // macOS permissions
                    if (PlatformCapabilities.isMacOS) ...[
                      _PermissionTile(
                        icon: Icons.accessibility_new_outlined,
                        title: 'Accessibility',
                        description:
                            'Required for app detection',
                        granted: perms?[AppPermission.macosAccessibility] == PermissionGrantState.granted,
                        onOpen: () => ref
                            .read(permissionControllerProvider.notifier)
                            .request(AppPermission.macosAccessibility),
                      ),
                      const Divider(height: 1),
                      _PermissionTile(
                        icon: Icons.folder_outlined,
                        title: 'Full Disk Access',
                        description:
                            'Required for file vault protection',
                        granted: perms?[AppPermission.fullDiskAccess] == PermissionGrantState.granted,
                        onOpen: () => ref
                            .read(permissionControllerProvider.notifier)
                            .request(AppPermission.fullDiskAccess),
                      ),
                      const Divider(height: 1),
                      _PermissionTile(
                        icon: Icons.fingerprint,
                        title: 'Touch ID',
                        description:
                            'Quick biometric unlock',
                        granted: perms?[AppPermission.macosBiometrics] == PermissionGrantState.granted,
                        onOpen: () => ref
                            .read(permissionControllerProvider.notifier)
                            .request(AppPermission.macosBiometrics),
                      ),
                    ],

                    // Windows permissions
                    if (PlatformCapabilities.isWindows) ...[
                      _PermissionTile(
                        icon: Icons.fingerprint,
                        title: 'Windows Hello',
                        description:
                            'Biometric unlock',
                        granted: perms?[AppPermission.windowsHello] == PermissionGrantState.granted,
                        onOpen: () => ref
                            .read(permissionControllerProvider.notifier)
                            .request(AppPermission.windowsHello),
                      ),
                    ],

                    // Linux permissions
                    if (PlatformCapabilities.isLinux) ...[
                      _PermissionTile(
                        icon: Icons.key_outlined,
                        title: 'Keyring',
                        description:
                            'Secure credential storage',
                        granted: perms?[AppPermission.linuxKeyring] == PermissionGrantState.granted,
                        onOpen: () => ref
                            .read(permissionControllerProvider.notifier)
                            .request(AppPermission.linuxKeyring),
                      ),
                    ],

                    // Web permissions
                    if (kIsWeb) ...[
                      _PermissionTile(
                        icon: Icons.notifications_outlined,
                        title: 'Browser Notifications',
                        description:
                            'Security alerts in background',
                        granted: perms?[AppPermission.webNotifications] == PermissionGrantState.granted,
                        onOpen: () => ref
                            .read(permissionControllerProvider.notifier)
                            .request(AppPermission.webNotifications),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(title,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(color: AppColors.textSecondary)),
    );
  }
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _NavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        leading: Icon(icon, color: AppColors.textSecondary),
        title: Text(title),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing:
            const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        onTap: onTap,
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final bool granted;
  final VoidCallback onOpen;

  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.description,
    required this.granted,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon,
          color: granted ? AppColors.trusted : AppColors.caution),
      title: Text(title),
      subtitle: Text(description, style: const TextStyle(fontSize: 12)),
      trailing: granted
          ? const Icon(Icons.check_circle,
              color: AppColors.trusted, size: 20)
          : TextButton(
              onPressed: onOpen,
              child: const Text('Grant'),
            ),
    );
  }
}
