import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/layout/responsive_layout.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/backup_snapshot.dart';
import '../providers/backup_recovery_provider.dart';

class BackupRecoveryScreen extends ConsumerWidget {
  const BackupRecoveryScreen({super.key});

  String _scopeLabel(BackupScope s) =>
      s == BackupScope.fullConfiguration ? 'Full configuration' : 'Policies only';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshotsAsync = ref.watch(backupControllerProvider);
    final recoveryAsync = ref.watch(recoveryStateProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Recovery')),
      body: CenteredContent(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Cold-start recovery', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: recoveryAsync.when(
                loading: () => const LinearProgressIndicator(color: AppColors.primary),
                error: (_, __) => const Text('Recovery state unavailable'),
                data: (recovery) {
                  final label = switch (recovery.status) {
                    RecoveryStatus.none => 'No recovery in progress',
                    RecoveryStatus.identityPending => 'Awaiting identity re-verification',
                    RecoveryStatus.verified => 'Identity verified — ready to restore',
                    RecoveryStatus.restored => 'Configuration restored',
                  };
                  return Row(
                    children: [
                      Icon(
                        recovery.status == RecoveryStatus.none
                            ? Icons.restore_outlined
                            : Icons.hourglass_bottom_outlined,
                        color: AppColors.accent,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Text(label)),
                      if (recovery.status == RecoveryStatus.none)
                        TextButton(
                          onPressed: () {
                            ref.read(backupRecoveryRepositoryProvider).initiateRecovery();
                            ref.invalidate(recoveryStateProvider);
                          },
                          child: const Text('Start'),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Post-reset recovery re-establishes security policies only after full '
              're-authentication. AppLockX cannot prevent factory reset via recovery mode, '
              'bootloader flashing, or firmware-level modification.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Snapshots', style: Theme.of(context).textTheme.titleMedium),
              PopupMenuButton<BackupScope>(
                icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
                onSelected: (scope) =>
                    ref.read(backupControllerProvider.notifier).createSnapshot(scope),
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: BackupScope.policiesOnly,
                    child: Text('Backup policies only'),
                  ),
                  const PopupMenuItem(
                    value: BackupScope.fullConfiguration,
                    child: Text('Backup full configuration'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          snapshotsAsync.when(
            loading: () =>
                const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator(color: AppColors.primary))),
            error: (e, _) => Center(child: Text('Failed to load snapshots: $e')),
            data: (snapshots) {
              if (snapshots.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text('No backups yet', style: TextStyle(color: AppColors.textSecondary)),
                  ),
                );
              }
              return Column(
                children: snapshots.map((s) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: const Icon(Icons.inventory_2_outlined, color: AppColors.primary),
                      title: Text(_scopeLabel(s.scope)),
                      subtitle: Text(
                        '${DateFormat('MMM d, yyyy h:mm a').format(s.createdAt)} · '
                        '${(s.sizeBytes / 1024).toStringAsFixed(1)} KB · encrypted',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppColors.untrusted),
                        onPressed: () =>
                            ref.read(backupControllerProvider.notifier).deleteSnapshot(s.id),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          ],
        ),
      ),
    );
  }
}
