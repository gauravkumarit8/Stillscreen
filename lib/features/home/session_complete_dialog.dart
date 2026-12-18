import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/achievements.dart';
import '../../core/levels.dart';
import '../../core/pomodoro.dart';
import '../../l10n/l10n.dart';

enum CompleteChoice { done, again, breakTime }

/// Shown when a focus session ends: a small moment of "well done", with what
/// the session added up to and any badges it unlocked.
Future<CompleteChoice> showSessionComplete(
  BuildContext context, {
  required int minutes,
  required int streak,
  required int todayMinutes,
  required int goal,
  required List<Achievement> badges,
  PomodoroRound? round,
  FocusLevel? levelUp,
}) async {
  final choice = await showDialog<CompleteChoice>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      final text = Theme.of(ctx).textTheme;
      final progress = (todayMinutes / goal).clamp(0.0, 1.0);
      final l10n = ctx.l10n;
      final streakText =
          streak == 0 ? l10n.completeGoodStart : l10n.completeStreak(streak);

      return AlertDialog(
        title: Text(l10n.completeTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.completeMinutesFocused(minutes),
                style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              if (round != null) ...[
                Text(
                  round.isLastOfCycle
                      ? l10n.completeCycleDone(round.labelOf(l10n))
                      : round.labelOf(l10n),
                  style: text.titleSmall?.copyWith(color: stillTeal),
                ),
                const SizedBox(height: 4),
              ],
              Text(streakText),
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                color: stillTeal,
                backgroundColor: ctx.line,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 6),
              Text(todayMinutes >= goal
                  ? l10n.completeGoalReached
                  : l10n.todayMinutesOfGoal(todayMinutes, goal)),
              if (levelUp != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: stillTeal.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: stillTeal),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.spa_outlined, color: stillTeal),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.levelUpTitle,
                              style: text.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            Text(l10n.levelUpNow(levelUp.labelOf(l10n))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (badges.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  l10n.newBadges(badges.length),
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                for (final b in badges)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.emoji_events_outlined,
                            size: 20, color: stillTeal),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(
                                '${b.titleOf(l10n)}: ${b.descriptionOf(l10n)}')),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(CompleteChoice.done),
            child: Text(l10n.done),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(CompleteChoice.breakTime),
            child: Text(
                l10n.completeBreak(round?.breakMinutes ?? shortBreakMinutes)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(CompleteChoice.again),
            child: Text(l10n.anotherSession),
          ),
        ],
      );
    },
  );
  return choice ?? CompleteChoice.done;
}
