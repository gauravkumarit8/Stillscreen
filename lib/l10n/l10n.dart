import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/widgets.dart';

import '../core/achievements.dart';
import '../core/app_packs.dart';
import '../core/insights.dart';
import '../core/levels.dart';
import '../core/models.dart';
import '../core/pomodoro.dart';
import '../core/weekly_recap.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

/// Short access to the translated texts: `context.l10n.continueAction`.
extension AppL10n on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// The translated texts that belong to each [UserMode].
extension UserModeText on UserMode {
  String titleOf(AppLocalizations l10n) => switch (this) {
        UserMode.student => l10n.modeStudentTitle,
        UserMode.professional => l10n.modeProfessionalTitle,
      };

  String taglineOf(AppLocalizations l10n) => switch (this) {
        UserMode.student => l10n.modeStudentTagline,
        UserMode.professional => l10n.modeProfessionalTagline,
      };

  List<String> benefitsOf(AppLocalizations l10n) => switch (this) {
        UserMode.student => [
            l10n.modeStudentBenefit1,
            l10n.modeStudentBenefit2,
            l10n.modeStudentBenefit3,
          ],
        UserMode.professional => [
            l10n.modeProfessionalBenefit1,
            l10n.modeProfessionalBenefit2,
            l10n.modeProfessionalBenefit3,
          ],
      };
}

/// Minutes as "45 min", "2 h" or "2 h 5 min".
String durationText(AppLocalizations l10n, int minutes) {
  if (minutes < 60) return l10n.minutesShort(minutes);
  final rest = minutes % 60;
  return rest == 0
      ? l10n.durationHours(minutes ~/ 60)
      : l10n.durationHoursMinutes(minutes ~/ 60, rest);
}

String _levelName(AppLocalizations l10n, int index, String fallback) =>
    switch (index) {
      1 => l10n.levelName1,
      2 => l10n.levelName2,
      3 => l10n.levelName3,
      4 => l10n.levelName4,
      5 => l10n.levelName5,
      6 => l10n.levelName6,
      7 => l10n.levelName7,
      8 => l10n.levelName8,
      _ => fallback,
    };

extension FocusLevelText on FocusLevel {
  String nameOf(AppLocalizations l10n) => _levelName(l10n, index, name);

  String labelOf(AppLocalizations l10n) => l10n.levelLabel(index, nameOf(l10n));

  /// "1 h 2 min to Sapling", or a note that the top level is reached.
  String toNextOf(AppLocalizations l10n) {
    if (isTop) return l10n.levelTopReached;
    return l10n.levelToNext(
      durationText(l10n, minutesToNext ?? 0),
      _levelName(l10n, index + 1, nextName ?? ''),
    );
  }
}

extension AchievementText on Achievement {
  String titleOf(AppLocalizations l10n) => switch (id) {
        'first_session' => l10n.achFirstSessionTitle,
        'streak_3' => l10n.achStreak3Title,
        'streak_7' => l10n.achStreak7Title,
        'streak_30' => l10n.achStreak30Title,
        'hours_5' => l10n.achHours5Title,
        'hours_25' => l10n.achHours25Title,
        'hours_100' => l10n.achHours100Title,
        'long_session' => l10n.achLongSessionTitle,
        'early_bird' => l10n.achEarlyBirdTitle,
        _ => title,
      };

  String descriptionOf(AppLocalizations l10n) => switch (id) {
        'first_session' => l10n.achFirstSessionDesc,
        'streak_3' => l10n.achStreak3Desc,
        'streak_7' => l10n.achStreak7Desc,
        'streak_30' => l10n.achStreak30Desc,
        'hours_5' => l10n.achHours5Desc,
        'hours_25' => l10n.achHours25Desc,
        'hours_100' => l10n.achHours100Desc,
        'long_session' => l10n.achLongSessionDesc,
        'early_bird' => l10n.achEarlyBirdDesc,
        _ => description,
      };
}

/// Monday is 1 and Sunday is 7, like [DateTime.weekday].
String weekdayNameOf(AppLocalizations l10n, int weekday) => switch (weekday) {
      1 => l10n.weekday1,
      2 => l10n.weekday2,
      3 => l10n.weekday3,
      4 => l10n.weekday4,
      5 => l10n.weekday5,
      6 => l10n.weekday6,
      _ => l10n.weekday7,
    };

/// One friendly sentence for the top of the recap card.
String recapHeadlineOf(AppLocalizations l10n, WeeklyRecap r) {
  if (r.thisWeekMinutes == 0) return l10n.recapNone;
  final total = durationText(l10n, r.thisWeekMinutes);
  if (r.lastWeekMinutes == 0) return l10n.recapStart(total);
  if (r.change > 0) return l10n.recapMore(total, durationText(l10n, r.change));
  if (r.change < 0) return l10n.recapLess(total, durationText(l10n, -r.change));
  return l10n.recapSame(total);
}

String? bestDayLineOf(AppLocalizations l10n, WeeklyRecap r) {
  final day = r.bestDay;
  if (day == null || r.bestDayMinutes == 0) return null;
  return l10n.recapBestDay(
    weekdayNameOf(l10n, day.weekday),
    durationText(l10n, r.bestDayMinutes),
  );
}

String dayPartNameOf(AppLocalizations l10n, DayPart part) => switch (part) {
      DayPart.morning => l10n.dayPartMorning,
      DayPart.afternoon => l10n.dayPartAfternoon,
      DayPart.evening => l10n.dayPartEvening,
      DayPart.night => l10n.dayPartNight,
    };

extension PomodoroRoundText on PomodoroRound {
  String labelOf(AppLocalizations l10n) =>
      l10n.pomodoroRound(round, pomodoroRoundsPerCycle);
}

extension AppPackText on AppPack {
  String nameOf(AppLocalizations l10n) => switch (id) {
        'social' => l10n.packSocial,
        'video' => l10n.packVideo,
        'games' => l10n.packGames,
        'messaging' => l10n.packMessaging,
        'shopping' => l10n.packShopping,
        'work' => l10n.packWork,
        _ => name,
      };
}

/// Quick picks for the subject dialog, in the user's language.
List<String> suggestedSubjectsOf(AppLocalizations l10n, UserMode? mode) =>
    mode == UserMode.professional
        ? [
            l10n.subjectDeepWork,
            l10n.subjectWriting,
            l10n.subjectCoding,
            l10n.subjectEmail,
            l10n.subjectLearning,
          ]
        : [
            l10n.subjectMaths,
            l10n.subjectPhysics,
            l10n.subjectChemistry,
            l10n.subjectBiology,
            l10n.subjectEnglish,
            l10n.subjectRevision,
          ];

/// The texts in the phone's language, for code that has no [BuildContext]
/// (for example the reminder notification). Falls back to English when the
/// phone's language is not one of the supported ones.
AppLocalizations currentL10n() => lookupAppLocalizations(
      basicLocaleListResolution(
        PlatformDispatcher.instance.locales,
        AppLocalizations.supportedLocales,
      ),
    );

/// Notification wording for each mode.
(String, String) reminderTextOf(AppLocalizations l10n, UserMode? mode) =>
    switch (mode) {
      UserMode.professional => (
          l10n.reminderProfessionalTitle,
          l10n.reminderProfessionalBody,
        ),
      _ => (l10n.reminderStudentTitle, l10n.reminderStudentBody),
    };

/// The message for "Challenge a friend". Plain text, so it works in any chat
/// app, and it carries the store link when one is set.
String challengeTextOf(
  AppLocalizations l10n, {
  int streak = 0,
  String link = '',
}) {
  final body = streak > 0 ? l10n.challengeStreakText(streak) : l10n.challengeText;
  return link.isEmpty ? body : '$body\n$link';
}

/// The text that travels with the shared streak image.
String shareCaptionOf(
  AppLocalizations l10n, {
  required int streak,
  required int totalMinutes,
  String link = '',
}) {
  final base = streak > 0
      ? l10n.shareCaptionStreak(streak)
      : l10n.shareCaptionTotal(durationText(l10n, totalMinutes));
  return link.isEmpty ? base : '$base\n$link';
}
