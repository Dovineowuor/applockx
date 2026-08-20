import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/layout/responsive_layout.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/activity_log_entry.dart';
import '../providers/activity_log_provider.dart';

class ActivityLogScreen extends ConsumerWidget {
  const ActivityLogScreen({super.key});

  IconData _iconFor(ActivityLogCategory c) {
    switch (c) {
      case ActivityLogCategory.authentication:
        return Icons.password_outlined;
      case ActivityLogCategory.appLock:
        return Icons.apps_outlined;
      case ActivityLogCategory.policy:
        return Icons.rule_outlined;
      case ActivityLogCategory.antiTheft:
        return Icons.shield_moon_outlined;
      case ActivityLogCategory.dpc:
        return Icons.admin_panel_settings_outlined;
      case ActivityLogCategory.fileProtection:
        return Icons.folder_special_outlined;
      case ActivityLogCategory.system:
        return Icons.settings_suggest_outlined;
    }
  }

  Color _severityColor(ActivityLogSeverity s) {
    switch (s) {
      case ActivityLogSeverity.critical:
        return AppColors.untrusted;
      case ActivityLogSeverity.warning:
        return AppColors.caution;
      case ActivityLogSeverity.info:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(activityLogControllerProvider);
    final selectedCategory = ref.watch(selectedLogCategoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity Log'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Clear log',
            onPressed: () => ref.read(activityLogControllerProvider.notifier).clearAll(),
          ),
        ],
      ),
      body: CenteredContent(
        child: Column(
          children: [
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('All'),
                      selected: selectedCategory == null,
                      selectedColor: AppColors.primaryMuted,
                      backgroundColor: AppColors.surfaceElevated,
                      onSelected: (_) =>
                          ref.read(activityLogControllerProvider.notifier).filterBy(null),
                    ),
                  ),
                  ...ActivityLogCategory.values.map((c) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(c.name),
                        selected: selectedCategory == c,
                        selectedColor: AppColors.primaryMuted,
                        backgroundColor: AppColors.surfaceElevated,
                        onSelected: (_) =>
                            ref.read(activityLogControllerProvider.notifier).filterBy(c),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: logsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
                error: (e, _) => Center(child: Text('Failed to load log: $e')),
                data: (entries) {
                  if (entries.isEmpty) {
                    return const Center(
                      child: Text('No activity recorded', style: TextStyle(color: AppColors.textSecondary)),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final e = entries[i];
                      return Card(
                        child: ListTile(
                          leading: Icon(_iconFor(e.category), color: _severityColor(e.severity)),
                          title: Text(e.message),
                          subtitle: Text(DateFormat('MMM d, h:mm a').format(e.timestamp)),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _severityColor(e.severity).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              e.severity.name,
                              style: TextStyle(color: _severityColor(e.severity), fontSize: 11),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
