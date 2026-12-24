import 'package:flutter_test/flutter_test.dart';
import 'package:focus/core/block_diagnostics.dart';

void main() {
  test('finds the slowest delay in the log', () {
    const log = '17:22:39 com.instagram.android blocking it (event 7060 ms late)\n'
        '17:22:39 com.miui.home same app again, ignored (event 8806 ms late)\n'
        '17:22:39 com.instagram.android blocking it (event 12759 ms late)\n'
        '17:20:37 com.google.android.youtube blocking it';
    expect(worstEventDelayMs(log), 12759);
  });

  test('is zero when nothing was late', () {
    expect(worstEventDelayMs(''), 0);
    expect(worstEventDelayMs('17:20:37 com.x blocking it'), 0);
  });

  test('small delays are below the warning level', () {
    expect(worstEventDelayMs('x (event 521 ms late)'), lessThan(eventDelayWarningMs));
    expect(worstEventDelayMs('x (event 4338 ms late)'),
        greaterThanOrEqualTo(eventDelayWarningMs));
  });
}
