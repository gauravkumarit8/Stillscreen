import 'package:flutter_test/flutter_test.dart';
import 'package:focus/core/first_test.dart';

FirstTestStatus check({
  int? startedAt = 1000,
  bool done = false,
  int attemptAt = 0,
  String result = '',
  int now = 2000,
}) =>
    evaluateFirstTest(
      startedAt: startedAt,
      done: done,
      attemptAt: attemptAt,
      attemptResult: result,
      now: now,
    );

void main() {
  test('nothing to show without a test or once it is done', () {
    expect(check(startedAt: null), FirstTestStatus.none);
    expect(check(done: true), FirstTestStatus.none);
  });

  test('waits while no blocked app has been opened', () {
    expect(check(now: 1000 + 10 * 1000), FirstTestStatus.waiting);
  });

  test('asks if it helps after 45 seconds with no block', () {
    expect(check(now: 1000 + 45 * 1000), FirstTestStatus.needsHelp);
  });

  test('a block after the start means it worked', () {
    expect(
      check(attemptAt: 1500, result: 'opened the screen'),
      FirstTestStatus.worked,
    );
    expect(
      check(
        attemptAt: 1500,
        result: 'block screen was not in front, showed an overlay instead',
      ),
      FirstTestStatus.worked,
    );
  });

  test('a block from before the test does not count', () {
    expect(
      check(attemptAt: 500, result: 'opened the screen'),
      FirstTestStatus.waiting,
    );
  });

  test('a screen that could not open needs help', () {
    expect(
      check(attemptAt: 1500, result: 'could not open the screen (X)'),
      FirstTestStatus.needsHelp,
    );
  });
}
