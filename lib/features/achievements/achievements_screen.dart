import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/achievements.dart';
import '../../core/goal.dart';
import '../../core/session_log.dart';
import '../../l10n/l10n.dart';

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = FocusStats(
      ref.watch(sessionLogProvider),
      goals: ref.watch(goalHistoryProvider),
    );
    final all = computeAchievements(stats);
    final unlocked = all.where((a) => a.unlocked).length;
    final text = Theme.of(context).textTheme;
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.achievementsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(l10n.achievementsUnlocked(unlocked, all.length),
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          for (final a in all)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Opacity(
                opacity: a.unlocked ? 1 : 0.55,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: a.unlocked ? stillTeal : context.line,
                      width: a.unlocked ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        a.unlocked ? Icons.emoji_events : Icons.lock_outline,
                        color: a.unlocked ? stillTeal : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.titleOf(l10n),
                                style: text.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w600)),
                            Text(a.descriptionOf(l10n)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
