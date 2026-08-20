import '../../../../core/database/app_database.dart';
import '../../domain/entities/anti_theft_event.dart';
import '../../domain/repositories/anti_theft_repository.dart';

class AntiTheftRepositoryImpl implements AntiTheftRepository {
  final AppDatabase _db;
  AntiTheftRepositoryImpl({AppDatabase? db}) : _db = db ?? AppDatabase.instance;

  AntiTheftEventType _parseType(String raw) => AntiTheftEventType.values.firstWhere(
        (t) => t.name == raw,
        orElse: () => AntiTheftEventType.failedUnlockBurst,
      );

  AntiTheftEvent _fromRow(Map<String, Object?> row) {
    return AntiTheftEvent(
      id: row['id'] as String,
      type: _parseType(row['type'] as String),
      timestamp: DateTime.fromMillisecondsSinceEpoch(row['timestamp'] as int),
      riskScore: row['risk_score'] as double,
      description: row['description'] as String,
    );
  }

  @override
  Future<List<AntiTheftEvent>> getEvents() async {
    final db = await _db.database;
    final rows = await db.query('anti_theft_events', orderBy: 'timestamp DESC', limit: 50);
    return rows.map(_fromRow).toList();
  }

  @override
  Future<void> recordEvent(AntiTheftEvent event) async {
    final db = await _db.database;
    await db.insert('anti_theft_events', {
      'id': event.id,
      'type': event.type.name,
      'timestamp': event.timestamp.millisecondsSinceEpoch,
      'risk_score': event.riskScore,
      'description': event.description,
    });
  }
}
