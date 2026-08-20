import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/layout/responsive_layout.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/security_policy.dart';
import '../providers/policy_provider.dart';

class PolicyScreen extends ConsumerWidget {
  const PolicyScreen({super.key});

  Color _severityColor(PolicySeverity s) {
    switch (s) {
      case PolicySeverity.critical:
        return AppColors.untrusted;
      case PolicySeverity.high:
        return AppColors.caution;
      case PolicySeverity.medium:
        return AppColors.accent;
      case PolicySeverity.low:
      case PolicySeverity.info:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final policiesAsync = ref.watch(policyControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Policy Engine')),
      body: CenteredContent(
        child: policiesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
          error: (e, _) => Center(child: Text('Failed to load policies: $e')),
          data: (policies) => ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: policies.length,
            itemBuilder: (context, i) {
              final p = policies[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: Container(
                    width: 8,
                    decoration: BoxDecoration(
                      color: _severityColor(p.severity),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  title: Text(p.name),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(p.description, style: const TextStyle(fontSize: 13)),
                  ),
                  trailing: Switch(
                    value: p.enabled,
                    activeThumbColor: AppColors.primary,
                    onChanged: (v) => ref.read(policyControllerProvider.notifier).toggle(p.id, v),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
