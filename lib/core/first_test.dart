import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Length of the short test session offered during setup.
const firstTestMinutes = 5;

/// When the test was started (milliseconds since 1970) and whether the person
/// has finished with it.
const firstTestStartKey = 'first_test_start';
const firstTestDoneKey = 'first_test_done';

/// Set by the setup screen when the person taps "Start a test". Home sees it,
/// runs the usual start checks and begins the session.
final pendingFirstTestProvider = StateProvider<bool>((_) => false);

enum FirstTestStatus {
  /// No test in progress.
  none,

  /// Running, and no blocked app has been opened yet.
  waiting,

  /// A blocked app was opened and Stillscreen stepped in.
  worked,

  /// Nothing happened for a while, or the block screen could not be shown.
  needsHelp,
}

/// Decides what to tell the person during the test, from the time it started
/// and the last block attempt the blocking service recorded.
FirstTestStatus evaluateFirstTest({
  required int? startedAt,
  required bool done,
  required int attemptAt,
  required String attemptResult,
  required int now,
  int helpAfterMillis = 45 * 1000,
}) {
  if (done || startedAt == null) return FirstTestStatus.none;
  if (attemptAt >= startedAt) {
    return attemptResult.startsWith('could not')
        ? FirstTestStatus.needsHelp
        : FirstTestStatus.worked;
  }
  return now - startedAt >= helpAfterMillis
      ? FirstTestStatus.needsHelp
      : FirstTestStatus.waiting;
}
