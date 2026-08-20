import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/layout/responsive_layout.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/anti_theft_provider.dart';

class AntiTheftScreen extends ConsumerWidget {
  const AntiTheftScreen({super.key});

  IconData _iconFor(String typeName) {
    switch (typeName) {
      case 'AntiTheftEventType.failedUnlockBurst':
        return Icons.pin_outlined;
      case 'AntiTheftEventType.simChanged':
        return Icons.sim_card_alert_outlined;
      case 'AntiTheftEventType.unknownLocationUnlock':
        return Icons.location_on_outlined;
      case 'AntiTheftEventType.debuggerAttached':
        return Icons.bug_report_outlined;
      case 'AntiTheftEventType.signatureMismatch':
        return Icons.verified_outlined;
      case 'AntiTheftEventType.accessibilityServiceDisabled':
        return Icons.accessibility_new_outlined;
      default:
        return Icons.warning_amber_outlined;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventsAsync = ref.watch(antiTheftControllerProvider);
    final riskScore = ref.watch(currentRiskScoreProvider);
    final riskLabel = ref.watch(riskLevelLabelProvider);
    final riskColor = AppColors.riskColor(riskScore);

    return Scaffold(
      appBar: AppBar(title: const Text('Anti-Theft')),
      body: CenteredContent(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => ref.read(antiTheftControllerProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: riskColor.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.shield_moon_outlined, color: riskColor),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Current risk level',
                                style: Theme.of(context).textTheme.bodyMedium),
                            Text(riskLabel,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(color: riskColor)),
                          ],
                        ),
                      ),
                      Text('${(riskScore * 100).toStringAsFixed(0)}%',
                          style: TextStyle(
                              color: riskColor, fontSize: 22, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text('Recent anomalies', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              eventsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                ),
                error: (e, _) => Center(child: Text('Failed to load events: $e')),
                data: (events) {
                  if (events.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: Text('No anomalies recorded',
                            style: TextStyle(color: AppColors.textSecondary)),
                      ),
                    );
                  }
                  return Column(
                    children: events.map((e) {
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: Icon(_iconFor(e.type.toString()),
                              color: AppColors.riskColor(e.riskScore)),
                          title: Text(e.description),
                          subtitle: Text(DateFormat('MMM d, h:mm a').format(e.timestamp)),
                          trailing: Text('${(e.riskScore * 100).toStringAsFixed(0)}%',
                              style: TextStyle(color: AppColors.riskColor(e.riskScore))),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
