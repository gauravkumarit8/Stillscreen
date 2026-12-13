import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/installed_apps.dart';
import '../../core/models.dart';
import '../../core/prefs.dart';
import '../../core/winddown.dart';

/// Quick starting points for study hours: label, start and end minute of day.
const _studyPresets = <(String, int, int)>[
  ('After school', 16 * 60, 21 * 60),
  ('Evening', 18 * 60, 22 * 60),
  ('Early morning', 5 * 60, 8 * 60),
];

class WindDownScreen extends ConsumerWidget {
  const WindDownScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(windDownProvider);
    final apps = ref.watch(windDownAppsProvider);
    final chosenCount =
        installedCount(ref.watch(installedAppsProvider).valueOrNull, apps);
    final notifier = ref.read(windDownProvider.notifier);
    final student = ref.watch(userModeProvider) == UserMode.student;
    final focusApps = ref.watch(blockedAppsProvider);

    Future<void> pickTime({required bool isStart}) async {
      final current = isStart ? config.startMinute : config.endMinute;
      final picked = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
      );
      if (picked == null || !context.mounted) return;

      final minute = picked.hour * 60 + picked.minute;
      final other = isStart ? config.endMinute : config.startMinute;
      if (minute == other) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Start and end times cannot be the same.')),
        );
        return;
      }
      await notifier.update(isStart
          ? config.copyWith(startMinute: minute)
          : config.copyWith(endMinute: minute));
    }

    final sortedDays = config.days.toList()..sort();
    final summary = sortedDays.isEmpty
        ? 'Pick at least one day.'
        : '${student ? 'Your chosen apps are blocked' : 'Work apps are paused'} '
            'from ${formatMinute(context, config.startMinute)} '
            'to ${formatMinute(context, config.endMinute)}, starting on '
            '${sortedDays.map((d) => weekdayNames[d - 1]).join(', ')}.';

    return Scaffold(
      appBar: AppBar(
        title: Text(student ? 'Study hours' : 'End-of-day wind-down'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            student
                ? 'Block distractions at your usual study time. During these '
                    'hours, the apps you choose are blocked, with no focus '
                    'session needed.'
                : 'Switch off after work. During these hours, the work apps you '
                    'choose are paused, with no focus session needed.',
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(student ? 'Study hours' : 'Wind-down'),
            value: config.enabled,
            onChanged: (v) {
              var next = config.copyWith(enabled: v);
              // The built-in window (6:30 PM to 8 AM) suits an after-work
              // wind-down, not studying. Start students on an evening window.
              if (v &&
                  student &&
                  config.startMinute == 18 * 60 + 30 &&
                  config.endMinute == 8 * 60) {
                next = next.copyWith(startMinute: 18 * 60, endMinute: 22 * 60);
              }
              notifier.update(next);
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Starts'),
            trailing: Text(formatMinute(context, config.startMinute)),
            onTap: () => pickTime(isStart: true),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ends'),
            trailing: Text(formatMinute(context, config.endMinute)),
            onTap: () => pickTime(isStart: false),
          ),
          if (student) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final preset in _studyPresets)
                  ActionChip(
                    label: Text(preset.$1),
                    onPressed: () => notifier.update(config.copyWith(
                      startMinute: preset.$2,
                      endMinute: preset.$3,
                    )),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (var d = 1; d <= 7; d++)
                FilterChip(
                  label: Text(weekdayNames[d - 1]),
                  selected: config.days.contains(d),
                  onSelected: (on) {
                    final next = {...config.days};
                    on ? next.add(d) : next.remove(d);
                    notifier.update(config.copyWith(days: next));
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(summary),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(student ? 'Apps to block' : 'Work apps to pause'),
            subtitle: Text(chosenCount == 0
                ? (student
                    ? 'None chosen yet. Pick apps like social media and video.'
                    : 'None chosen yet. Pick apps like email and chat.')
                : '$chosenCount chosen'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/winddown-apps'),
          ),
          if (student && chosenCount == 0 && focusApps.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.copy_all_outlined),
                label: const Text('Use my focus apps'),
                onPressed: () => ref
                    .read(windDownAppsProvider.notifier)
                    .setMany(focusApps, selected: true),
              ),
            ),
        ],
      ),
    );
  }
}
