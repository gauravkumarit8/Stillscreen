import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus/core/models.dart';
import 'package:focus/core/session_log.dart';
import 'package:focus/core/subjects.dart';

SessionRecord session(DateTime start, int minutes, String? subject) =>
    SessionRecord(
      start: start,
      minutes: minutes,
      completed: true,
      subject: subject,
    );

void main() {
  group('cleanSubject', () {
    test('trims and tidies spaces', () {
      expect(cleanSubject('  Organic   chemistry '), 'Organic chemistry');
    });
    test('empty becomes null', () {
      expect(cleanSubject('   '), isNull);
      expect(cleanSubject(null), isNull);
    });
    test('long names are shortened', () {
      final cut = cleanSubject('a' * 40)!;
      expect(cut.length, maxSubjectLength);
    });
  });

  test('suggestions depend on the mode', () {
    expect(suggestedSubjects(UserMode.student), contains('Physics'));
    expect(suggestedSubjects(UserMode.professional), contains('Deep work'));
  });

  group('minutesBySubject', () {
    final now = DateTime(2026, 12, 12, 20);

    test('adds up, ignores case, sorts by time', () {
      final log = [
        session(DateTime(2026, 12, 12, 9), 30, 'Physics'),
        session(DateTime(2026, 12, 11, 9), 20, 'physics'),
        session(DateTime(2026, 12, 10, 9), 60, 'Maths'),
        session(DateTime(2026, 12, 10, 9), 45, null),
      ];
      final totals = minutesBySubject(log, now: now);
      expect(totals.map((t) => t.subject), ['Maths', 'Physics']);
      expect(totals.map((t) => t.minutes), [60, 50]);
    });

    test('leaves out sessions older than 7 days', () {
      final log = [session(DateTime(2026, 12, 1, 9), 60, 'Maths')];
      expect(minutesBySubject(log, now: now), isEmpty);
    });
  });

  group('SessionRecord subject', () {
    test('survives a save and load', () {
      final record = session(DateTime(2026, 12, 12, 9), 25, 'Biology');
      final loaded = decodeSessionLog(jsonEncode([record.toJson()]));
      expect(loaded.single.subject, 'Biology');
    });
    test('old entries without a subject still load', () {
      final old = {'s': 1700000000000, 'm': 25, 'c': true};
      final loaded = decodeSessionLog(jsonEncode([old]));
      expect(loaded.single.subject, isNull);
      expect(loaded.single.minutes, 25);
    });
  });
}
