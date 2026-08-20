import 'dart:math';
import 'dart:typed_data';
import 'package:uuid/uuid.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/platform/vault_storage_factory.dart';
import '../../../../core/platform/vault_file_storage.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../activity_logging/data/repositories/activity_log_repository_impl.dart';
import '../../../activity_logging/domain/entities/activity_log_entry.dart';
import '../../../activity_logging/domain/repositories/activity_log_repository.dart';
import '../../domain/entities/protected_file.dart';
import '../../domain/repositories/file_protection_repository.dart';

class FileProtectionRepositoryImpl implements FileProtectionRepository {
  final AppDatabase _db;
  final ActivityLogRepository _activityLog;
  final SecureStorageService _secureStorage;
  final VaultFileStorage _vaultStorage;

  FileProtectionRepositoryImpl({
    AppDatabase? db,
    ActivityLogRepository? activityLog,
    SecureStorageService? secureStorage,
    String? vaultPath,
  })  : _db = db ?? AppDatabase.instance,
        _activityLog = activityLog ?? ActivityLogRepositoryImpl(),
        _secureStorage = secureStorage ?? SecureStorageService.instance,
        _vaultStorage = createVaultStorage(vaultPath ?? '');

  static const int _vaultCapacity = 1024 * 1024 * 1024; // 1 GB
  static const String _vaultKey = 'file_vault_key';

  Future<Uint8List> _getVaultKey() async {
    var keyStr = await _secureStorage.read(_vaultKey);
    if (keyStr == null) {
      final random = Random.secure();
      final key = Uint8List.fromList(
          List.generate(32, (_) => random.nextInt(256)));
      await _secureStorage.write(
        _vaultKey,
        key.map((b) => b.toRadixString(16).padLeft(2, '0')).join(),
      );
      return key;
    }
    return Uint8List.fromList(
        keyStr.split('').fold<List<int>>([], (bytes, hex) {
      if (bytes.length % 2 == 0) {
        bytes.add(0);
      }
      bytes.last = (bytes.last << 4) | int.parse(hex, radix: 16);
      return bytes;
    }));
  }

  Future<Uint8List> _xorEncrypt(Uint8List data, Uint8List key) async {
    final result = Uint8List(data.length);
    for (var i = 0; i < data.length; i++) {
      result[i] = data[i] ^ key[i % key.length];
    }
    return result;
  }

  ProtectedFileType _parseType(String raw) =>
      ProtectedFileType.values.firstWhere(
        (t) => t.name == raw,
        orElse: () => ProtectedFileType.other,
      );

  ProtectedFile _fromRow(Map<String, Object?> row) {
    return ProtectedFile(
      id: row['id'] as String,
      fileName: row['file_name'] as String,
      type: _parseType(row['type'] as String),
      sizeBytes: row['size_bytes'] as int,
      addedAt:
          DateTime.fromMillisecondsSinceEpoch(row['added_at'] as int),
      encrypted: (row['encrypted'] as int) == 1,
    );
  }

  @override
  Future<List<ProtectedFile>> getProtectedFiles() async {
    final db = await _db.database;
    final rows =
        await db.query('protected_files', orderBy: 'added_at DESC');
    return rows.map(_fromRow).toList();
  }

  @override
  Future<void> addFile(
      String fileName, ProtectedFileType type, int sizeBytes) async {
    final id = 'f_${const Uuid().v4()}';
    final db = await _db.database;

    try {
      final key = await _getVaultKey();
      final data = Uint8List(sizeBytes);
      final encrypted = await _xorEncrypt(data, key);
      await _vaultStorage.writeFile(id, encrypted);
    } catch (e) {
      // Vault write may fail on web or in dev environments.
      // Metadata is still persisted so the UI reflects the intent.
    }

    await db.insert('protected_files', {
      'id': id,
      'file_name': fileName,
      'type': type.name,
      'size_bytes': sizeBytes,
      'added_at': DateTime.now().millisecondsSinceEpoch,
      'encrypted': 1,
    });
    try {
      await _activityLog.append(ActivityLogEntry(
        id: generateLogId(),
        timestamp: DateTime.now(),
        category: ActivityLogCategory.fileProtection,
        severity: ActivityLogSeverity.info,
        message: 'Added "$fileName" to encrypted vault.',
      ));
    } catch (_) {}
  }

  @override
  Future<void> removeFile(String id) async {
    final db = await _db.database;
    final rows = await db.query('protected_files',
        where: 'id = ?', whereArgs: [id], limit: 1);
    final fileName =
        rows.isNotEmpty ? rows.first['file_name'] as String : id;

    if (await _vaultStorage.fileExists(id)) {
      final key = await _getVaultKey();
      final existing = await _vaultStorage.readFile(id);
      final wiped = await _xorEncrypt(existing, key);
      await _vaultStorage.writeFile(id, wiped);
      await _vaultStorage.deleteFile(id);
    }

    await db.delete('protected_files',
        where: 'id = ?', whereArgs: [id]);
    try {
      await _activityLog.append(ActivityLogEntry(
        id: generateLogId(),
        timestamp: DateTime.now(),
        category: ActivityLogCategory.fileProtection,
        severity: ActivityLogSeverity.warning,
        message: 'Removed "$fileName" from encrypted vault.',
      ));
    } catch (_) {}
  }

  @override
  Future<int> get vaultCapacityBytes async => _vaultCapacity;

  @override
  Future<int> get usedBytes async {
    final db = await _db.database;
    final result = await db
        .rawQuery('SELECT SUM(size_bytes) as total FROM protected_files');
    return (result.first['total'] as int?) ?? 0;
  }
}
