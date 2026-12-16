import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/installed_apps.dart';
import '../../core/models.dart';
import '../../core/prefs.dart';
import '../../l10n/l10n.dart';
import '../professional/winddown_card.dart';
import '../student/exam_card.dart';

/// Everything you set up once and revisit now and then: the exam date,
/// study hours (or the work wind-down) and the apps to block.
class PlanScreen extends ConsumerWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final mode = ref.watch(userModeProvider);
    final student = mode == UserMode.student;
    final blockedCount = installedCount(
      ref.watch(installedAppsProvider).valueOrNull,
      ref.watch(blockedAppsProvider),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.planTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (student) ...[
            const ExamCard(),
            const SizedBox(height: 16),
          ],
          const WindDownCard(),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.planAppsTitle),
            subtitle: Text(blockedCount == 0
                ? l10n.planAppsNone
                : l10n.planAppsCount(blockedCount)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/apps'),
          ),
          const SizedBox(height: 8),
          Text(
            student ? l10n.planHintStudent : l10n.planHintProfessional,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
