import 'package:flutter_test/flutter_test.dart';
import 'package:applockx/features/session/presentation/providers/session_provider.dart';

void main() {
  group('SessionController', () {
    late SessionController controller;

    setUp(() {
      controller = SessionController();
    });

    tearDown(() {
      controller.dispose();
    });

    test('initial state is null', () {
      expect(controller.state, isNull);
    });

    test('issue creates a new session', () {
      controller.issue();
      expect(controller.state, isNotNull);
      expect(controller.state!.token, isNotEmpty);
      expect(controller.state!.expiresAt.isAfter(controller.state!.issuedAt), isTrue);
    });

    test('issue with custom duration sets correct expiry', () {
      final beforeIssue = DateTime.now();
      controller.issue(duration: const Duration(minutes: 10));
      final afterIssue = DateTime.now();
      final session = controller.state!;
      expect(session.expiresAt.isAfter(beforeIssue.add(const Duration(minutes: 9))), isTrue);
      expect(session.expiresAt.isBefore(afterIssue.add(const Duration(minutes: 11))), isTrue);
    });

    test('invalidate clears the session', () {
      controller.issue();
      expect(controller.state, isNotNull);
      controller.invalidate();
      expect(controller.state, isNull);
    });

    test('extend pushes expiry forward', () {
      controller.issue(duration: const Duration(minutes: 5));
      final originalExpiry = controller.state!.expiresAt;
      controller.extend(const Duration(minutes: 5));
      expect(controller.state!.expiresAt.isAfter(originalExpiry), isTrue);
    });

    test('extend on null state does not throw', () {
      expect(() => controller.extend(const Duration(minutes: 5)), returnsNormally);
    });

    test('session has a non-empty token', () {
      controller.issue();
      expect(controller.state!.token, isNotEmpty);
      expect(controller.state!.token.length, greaterThanOrEqualTo(32));
    });
  });
}
