import '../entities/anti_theft_event.dart';

abstract class AntiTheftRepository {
  Future<List<AntiTheftEvent>> getEvents();
  Future<void> recordEvent(AntiTheftEvent event);
}
