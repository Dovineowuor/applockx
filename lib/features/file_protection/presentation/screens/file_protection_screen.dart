import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/layout/responsive_layout.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/protected_file.dart';
import '../providers/file_protection_provider.dart';

class FileProtectionScreen extends ConsumerWidget {
  const FileProtectionScreen({super.key});

  IconData _iconFor(ProtectedFileType type) {
    switch (type) {
      case ProtectedFileType.image:
        return Icons.image_outlined;
      case ProtectedFileType.video:
        return Icons.videocam_outlined;
      case ProtectedFileType.document:
        return Icons.description_outlined;
      case ProtectedFileType.other:
        return Icons.insert_drive_file_outlined;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filesAsync = ref.watch(fileProtectionControllerProvider);
    final usageAsync = ref.watch(vaultUsageProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('File Protection'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add file to vault (mock)',
            onPressed: () => ref.read(fileProtectionControllerProvider.notifier).addMockFile(
                  'new_document_${DateTime.now().millisecondsSinceEpoch % 1000}.pdf',
                  ProtectedFileType.document,
                  512000,
                ),
          ),
        ],
      ),
      body: CenteredContent(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: usageAsync.when(
                loading: () => const LinearProgressIndicator(color: AppColors.primary),
                error: (_, __) => const Text('Vault usage unavailable'),
                data: (usage) {
                  final usedMb = (usage.used / (1024 * 1024)).toStringAsFixed(1);
                  final capMb = (usage.capacity / (1024 * 1024)).toStringAsFixed(0);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Encrypted vault'),
                          Text('$usedMb MB / $capMb MB',
                              style: const TextStyle(color: AppColors.textSecondary)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: usage.ratio.clamp(0, 1),
                          minHeight: 8,
                          backgroundColor: AppColors.surfaceElevated,
                          color: usage.ratio > 0.85 ? AppColors.caution : AppColors.primary,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          filesAsync.when(
            loading: () =>
                const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator(color: AppColors.primary))),
            error: (e, _) => Center(child: Text('Failed to load vault: $e')),
            data: (files) {
              if (files.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: Text('Vault is empty', style: TextStyle(color: AppColors.textSecondary)),
                  ),
                );
              }
              return Column(
                children: files.map((f) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.surfaceElevated,
                        child: Icon(_iconFor(f.type), color: AppColors.primary, size: 20),
                      ),
                      title: Text(f.fileName),
                      subtitle: Text('${f.formattedSize} · encrypted',
                          style: const TextStyle(fontSize: 12)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppColors.untrusted),
                        onPressed: () =>
                            ref.read(fileProtectionControllerProvider.notifier).remove(f.id),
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
