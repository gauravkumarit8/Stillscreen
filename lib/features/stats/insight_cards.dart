import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/insights.dart';
import '../../core/levels.dart';
import '../../core/weekly_recap.dart';
import '../../l10n/l10n.dart';

BoxDecoration _frame(BuildContext context, {bool highlight = false}) =>
    BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: highlight ? stillTeal : context.line),
    );

/// The fuller level card for the stats screen, with a dot for every level.
class LevelCard extends StatelessWidget {
  const LevelCard({super.key, required this.level});

  final FocusLevel level;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _frame(context, highlight: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.spa_outlined, color: stillTeal),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.levelCardTitle,
                        style: text.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600)),
                    Text(level.labelOf(l10n)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: level.progress,
            minHeight: 8,
            color: stillTeal,
            backgroundColor: context.line,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 6),
          Text(level.toNextOf(l10n), style: text.bodySmall),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 1; i <= focusLevelCount; i++)
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i <= level.index ? stillTeal : Colors.transparent,
                    border: Border.all(
                      color: i <= level.index ? stillTeal : context.line,
                      width: 2,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// This week against last week.
class RecapCard extends StatelessWidget {
  const RecapCard({super.key, required this.recap, this.urgesResisted = 0});

  final WeeklyRecap recap;

  /// Times focus was chosen on a block screen in the last seven days.
  final int urgesResisted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final bestDay = bestDayLineOf(l10n, recap);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _frame(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_view_week_outlined, color: stillTeal),
              const SizedBox(width: 12),
              Text(l10n.recapThisWeek,
                  style:
                      text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 8),
          Text(recapHeadlineOf(l10n, recap)),
          if (recap.sessions > 0 || bestDay != null) ...[
            const SizedBox(height: 8),
            Text(
              [
                if (recap.sessions > 0) l10n.recapSessions(recap.sessions),
                if (bestDay != null) bestDay,
              ].join('  \u00B7  '),
              style: text.bodySmall,
            ),
          ],
          if (urgesResisted > 0) ...[
            const SizedBox(height: 8),
            Text(
              l10n.recapUrges(urgesResisted),
              style: text.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

/// A pattern spotted in the person's own history.
class InsightsCard extends StatelessWidget {
  const InsightsCard({super.key, required this.insights});

  final FocusInsights insights;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final part = insights.bestPart;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _frame(context),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb_outline, color: stillTeal),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.insightsTitle,
                    style:
                        text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                if (part != null)
                  Text(l10n.insightsBestPart(dayPartNameOf(l10n, part))),
                Text(l10n.insightsAverage(
                    durationText(l10n, insights.averageMinutes))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
