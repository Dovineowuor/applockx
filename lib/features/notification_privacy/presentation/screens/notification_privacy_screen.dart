import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/layout/responsive_layout.dart';
import '../../../../core/permissions/permission_provider.dart';
import '../../../../core/platform/platform_capabilities.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/glass_surface.dart';
import '../../domain/entities/notification_rule.dart';
import '../providers/notification_privacy_provider.dart';

class NotificationPrivacyScreen extends ConsumerWidget {
  const NotificationPrivacyScreen({super.key});

  String _modeLabel(MaskingMode mode) {
    switch (mode) {
      case MaskingMode.hideContent:
        return 'Hide content';
      case MaskingMode.hideAll:
        return 'Hide entirely';
      case MaskingMode.showTrusted:
        return 'Show when trusted';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (PlatformCapabilities.isIOS ||
        !PlatformCapabilities.supportsNotificationPrivacy) {
      return Scaffold(
        appBar: AppBar(title: const Text('Notification Privacy')),
        body: CenteredContent(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: GlassSurface(
              gradientBorder: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.notifications_off_outlined,
                      color: AppColors.caution, size: 28),
                  const SizedBox(height: 12),
                  Text(
                    PlatformCapabilities.isIOS
                        ? 'Not available on iOS'
                        : 'Not available on this platform',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    PlatformCapabilities.isIOS
                        ? 'There\'s no iOS API for one app to read or modify another app\'s '
                            'notifications — Apple\'s Notification Service Extension only lets an app '
                            'modify notifications belonging to itself. Notification content masking for '
                            'other apps isn\'t possible on this platform.'
                        : 'Notification content masking requires Android\'s NotificationListenerService. '
                            'On desktop and web platforms, this feature is not available.',
                    style: const TextStyle(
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

    final rulesAsync = ref.watch(notificationPrivacyControllerProvider);
    final permsAsync = ref.watch(permissionControllerProvider);
    final notificationGranted =
        permsAsync.valueOrNull?[AppPermission.notificationListener] == PermissionGrantState.granted;

    return Scaffold(
      appBar: AppBar(title: const Text('Notification Privacy')),
      body: CenteredContent(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Notification listener permission banner ──────────────
            if (!notificationGranted)
              Card(
                color: AppColors.surfaceElevated,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.warning_amber_outlined,
                              color: AppColors.caution),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Notification access not granted',
                              style:
                                  Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'AppLockX needs notification listener access to mask '
                        'sensitive content from locked apps. Tap "Grant" below '
                        'to open system settings and enable the AppLockX '
                        'notification listener.',
                        style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            height: 1.5),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => ref
                              .read(permissionControllerProvider.notifier)
                              .request(AppPermission.notificationListener),
                          icon: const Icon(Icons.settings, size: 18),
                          label:
                              const Text('Grant Notification Access'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (!notificationGranted) const SizedBox(height: 12),

            // ── Active notification count ────────────────────────────
            if (notificationGranted)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle,
                          color: AppColors.trusted, size: 20),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Notification listener active — masked notifications '
                          'will appear grouped in your notification tray.',
                          style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (notificationGranted) const SizedBox(height: 12),

            // ── Masking rules ────────────────────────────────────────
            rulesAsync.when(
              loading: () => const Center(
                  child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(
                          color: AppColors.primary))),
              error: (e, _) =>
                  Center(child: Text('Failed to load rules: $e')),
              data: (rules) => Column(
                children: rules.map((rule) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            title: Text(rule.displayName),
                            subtitle: Text(rule.packageName,
                                style: const TextStyle(fontSize: 12)),
                            value: rule.maskingEnabled,
                            activeThumbColor: AppColors.primary,
                            onChanged: notificationGranted
                                ? (v) => ref
                                    .read(
                                        notificationPrivacyControllerProvider
                                            .notifier)
                                    .toggleMasking(
                                        rule.packageName, v)
                                : null,
                          ),
                          if (rule.maskingEnabled)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                  16, 0, 16, 12),
                              child: Wrap(
                                spacing: 8,
                                children: MaskingMode.values.map((mode) {
                                  final selected = rule.mode == mode;
                                  return ChoiceChip(
                                    label: Text(_modeLabel(mode),
                                        style: const TextStyle(
                                            fontSize: 12)),
                                    selected: selected,
                                    selectedColor:
                                        AppColors.primaryMuted,
                                    backgroundColor:
                                        AppColors.surfaceElevated,
                                    onSelected: (_) => ref
                                        .read(
                                            notificationPrivacyControllerProvider
                                                .notifier)
                                        .setMode(
                                            rule.packageName, mode),
                                  );
                                }).toList(),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
