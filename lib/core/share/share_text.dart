String formatMinutes(int minutes) {
  if (minutes < 60) return '$minutes min';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? '$hours h' : '$hours h $rest min';
}

/// The message for "Challenge a friend". It is plain text, so it works in any
/// chat app, and it carries the store link when one is set.
String challengeText({int streak = 0, String link = ''}) {
  final intro = streak > 0
      ? "I'm on a $streak-day focus streak with Stillscreen. "
          'Think you can beat it?'
      : "I'm trying to focus better with Stillscreen.";
  final body = '$intro Take the 7-day focus challenge with me. '
      'It blocks distracting apps while you study, and it is free with no ads.';
  return link.isEmpty ? body : '$body\n$link';
}

/// The text that travels with the shared image.
String shareCaption({
  required int streak,
  required int totalMinutes,
  String link = '',
}) {
  final base = streak > 0
      ? "I'm on a $streak-day focus streak with Stillscreen."
      : "I've focused for ${formatMinutes(totalMinutes)} with Stillscreen.";
  return link.isEmpty ? base : '$base\n$link';
}
