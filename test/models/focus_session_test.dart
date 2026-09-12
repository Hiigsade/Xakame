import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:casood/models/focus_session.dart';

void main() {
  group('FocusSession', () {
    test('should create a FocusSession with required fields', () {
      final session = FocusSession(
        startTime: DateTime(2026, 9, 12, 10, 0),
        durationMinutes: 25,
        goal: 'Barashada Koodhka',
        completed: true,
      );

      expect(session.startTime, DateTime(2026, 9, 12, 10, 0));
      expect(session.durationMinutes, 25);
      expect(session.goal, 'Barashada Koodhka');
      expect(session.completed, true);
    });

    test('should serialize to JSON and back', () {
      final session = FocusSession(
        startTime: DateTime(2026, 9, 12, 10, 0),
        durationMinutes: 25,
        goal: 'Barashada Koodhka',
        completed: true,
      );

      final json = session.toJson();
      final restored = FocusSession.fromJson(json);

      expect(restored.startTime, session.startTime);
      expect(restored.durationMinutes, session.durationMinutes);
      expect(restored.goal, session.goal);
      expect(restored.completed, session.completed);
    });

    test('should handle JSON string round-trip', () {
      final session = FocusSession(
        startTime: DateTime(2026, 9, 12, 14, 30),
        durationMinutes: 45,
        goal: 'Akhriska Buugga',
        completed: false,
      );

      final encoded = jsonEncode(session.toJson());
      final decoded = jsonDecode(encoded) as Map<String, dynamic>;
      final restored = FocusSession.fromJson(decoded);

      expect(restored.startTime, session.startTime);
      expect(restored.durationMinutes, 45);
      expect(restored.goal, 'Akhriska Buugga');
      expect(restored.completed, false);
    });
  });
}
