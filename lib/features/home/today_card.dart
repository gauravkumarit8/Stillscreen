import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/exam.dart';
import '../../core/levels.dart';
import '../../core/session_log.dart';
import '../../l10n/l10n.dart';

/// One compact card with today's progress: the streak, the daily goal, the
/// level and, for students, the days left to their exam. Tapping it opens
/// the stats.
class TodayCard extends StatelessWidget {
  const TodayCard({
    super.key,
    required this.stats,
    required this.exam,
    required this.onTap,
  });

  final FocusStats stats;
  final Exam? exam;
  final VoidCallback onTap;

  String? _examLine(AppLocalizations l10n) {
    final e = exam;
    if (e == null) return null;
    final days = e.daysLeft;
    if (days < 0) return null;
    if (days == 0) return l10n.todayExamToday;
    if (days == 1) return l10n.todayExamTomorrow;
    return l10n.todayExamDays(days, e.name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final streak = stats.currentStreak;
    final goal = stats.todayGoal;
    final reached = stats.todayMinutes >= goal;
    final streakLabel =
        streak == 0 ? l10n.todayStartStreak : l10n.todayStreak(streak);
    final level = levelFor(stats.totalMinutes);
    final examLine = _examLine(l10n);

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, box) => Row(
                children: [
                  Icon(
                    Icons.local_fire_department_outlined,
                    color: streak > 0 ? stillTeal : context.line,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            streakLabel,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (stats.freezes > 0) ...[
                          const SizedBox(width: 10),
                          Tooltip(
                            message: l10n.todayRestDays(stats.freezes),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.ac_unit,
                                    size: 16, color: stillTeal),
                                const SizedBox(width: 2),
                                Text('${stats.freezes}'),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * 0.45),
                    child: Text(
                      level.labelOf(l10n),
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: (stats.todayMinutes / goal).clamp(0.0, 1.0),
              minHeight: 6,
              color: stillTeal,
              backgroundColor: context.line,
              borderRadius: BorderRadius.circular(3),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    reached
                        ? l10n.todayGoalReached
                        : l10n.todayMinutesOfGoal(stats.todayMinutes, goal),
                    style: text.bodySmall,
                  ),
                ),
                if (examLine != null) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      examLine,
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: stillTeal),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
