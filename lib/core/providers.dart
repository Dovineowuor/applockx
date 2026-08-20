import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/activity_logging/data/repositories/activity_log_repository_impl.dart';
import '../features/activity_logging/domain/repositories/activity_log_repository.dart';
import 'database/app_database.dart';
import 'network/method_channel_service.dart';
import 'storage/secure_storage_service.dart';

/// Centralized composition root for shared singleton dependencies.
///
/// Every repository that needs Database, SecureStorage, MethodChannel,
/// or ActivityLog should pull from these providers instead of
/// self-instantiating, ensuring true singleton sharing across the DI graph.
final databaseProvider = Provider<AppDatabase>((ref) => AppDatabase.instance);

final secureStorageServiceProvider = Provider<SecureStorageService>(
    (ref) => SecureStorageService.instance);

final methodChannelServiceProvider = Provider<MethodChannelService>(
    (ref) => MethodChannelService.instance);

final activityLogRepositoryProvider =
    Provider<ActivityLogRepository>((ref) => ActivityLogRepositoryImpl(
          db: ref.watch(databaseProvider),
        ));
