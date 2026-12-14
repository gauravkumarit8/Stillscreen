import 'models.dart';
import 'session_log.dart';

/// Longest subject name that is kept.
const maxSubjectLength = 24;

/// The subject chosen for the next session, remembered between sessions.
const lastSubjectKey = 'last_subject';

/// The subject of the session that is running now.
const sessionSubjectKey = 'session_subject';

/// Quick picks shown in the subject dialog.
List<String> suggestedSubjects(UserMode? mode) => mode == UserMode.professional
    ? const ['Deep work', 'Writing', 'Coding', 'Email', 'Learning']
    : const ['Maths', 'Physics', 'Chemistry', 'Biology', 'English', 'Revision'];

/// Tidies what the user typed. Returns null when nothing useful is left.
String? cleanSubject(String? raw) {
  final text = (raw ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
  if (text.isEmpty) return null;
  if (text.length <= maxSubjectLength) return text;
  return text.substring(0, maxSubjectLength).trimRight();
}

class SubjectMinutes {
  const SubjectMinutes(this.subject, this.minutes);

  final String subject;
  final int minutes;
}

/// Minutes per subject over the last [days] days (today included), most time
/// first. "Physics" and "physics" count as one subject. Sessions without a
/// subject are left out.
List<SubjectMinutes> minutesBySubject(
  List<SessionRecord> log, {
  required DateTime now,
  int days = 7,
}) {
  final since = DateTime(now.year, now.month, now.day - (days - 1));
  final names = <String, String>{};
  final totals = <String, int>{};
  for (final record in log) {
    final subject = record.subject;
    if (subject == null || record.start.isBefore(since)) continue;
    final key = subject.toLowerCase();
    names.putIfAbsent(key, () => subject);
    totals[key] = (totals[key] ?? 0) + record.minutes;
  }
  final result = [
    for (final entry in totals.entries)
      SubjectMinutes(names[entry.key]!, entry.value),
  ]..sort((a, b) => b.minutes.compareTo(a.minutes));
  return result;
}
